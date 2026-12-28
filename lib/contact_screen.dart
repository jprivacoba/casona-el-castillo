import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'analytics.dart';
import 'theme.dart';

// Reemplaza con tu ID de Formspree: https://formspree.io → New form → copia el ID
const _kFormspreeId = 'xyknkdqo';

// Envío principal: función de Netlify (netlify/functions/enviar.js, correo vía Resend).
// Respaldo: Formspree, solo si la función falla. Formspree retiene los envíos al pasar su
// límite mensual pero igual responde OK, por eso NO es el principal.
const _kEnviarEndpoint = '/.netlify/functions/enviar';

// Misma regla que EMAIL_RE en netlify/functions/enviar.js: si la función no acepta
// el correo, el aviso llega sin la opción de responder.
final _kEmailRe = RegExp(r'^[A-Za-z0-9._+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$');

Future<bool> _postJson(Uri url, Map<String, dynamic> body) async {
  try {
    final response = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 20));
    return response.statusCode < 400;
  } catch (_) {
    return false;
  }
}

class ContactSection extends StatefulWidget {
  const ContactSection({super.key});

  @override
  State<ContactSection> createState() => _ContactSectionState();
}

const List<String> _kTiposEvento = [
  'Matrimonio / ceremonia',
  'Evento corporativo',
  'Cumpleaños / celebración',
  'Sesión de fotos o producción audiovisual',
  'Otro',
];

class _ContactSectionState extends State<ContactSection> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _messageController = TextEditingController();
  final _dateController = TextEditingController();
  final _guestsController = TextEditingController();
  String? _tipoEvento;
  bool _isSent = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _messageController.dispose();
    _dateController.dispose();
    _guestsController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: DateTime(now.year + 3),
      helpText: 'Fecha aproximada del evento',
    );
    if (picked != null) {
      setState(() {
        _dateController.text = '${picked.day.toString().padLeft(2, '0')}-'
            '${picked.month.toString().padLeft(2, '0')}-${picked.year}';
      });
    }
  }

  // El botón queda lejos del primer campo (sobre todo en celular): sin aviso ni
  // scroll, un error de validación parece un envío que no hizo nada.
  void _mostrarCampoInvalido(BuildContext campo) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Revisa los campos marcados en rojo.')));
    Scrollable.ensureVisible(
      campo,
      alignment: 0.3,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _submitForm() async {
    final invalidos = _formKey.currentState!.validateGranularly();
    if (invalidos.isNotEmpty) {
      _mostrarCampoInvalido(invalidos.first.context);
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _isLoading = true);
    try {
      final isLocalhost = Uri.base.host == 'localhost' || Uri.base.host == '127.0.0.1';

      if (!isLocalhost) {
        final campos = {
          'nombre': _nameController.text,
          'celular': _phoneController.text,
          'correo': _emailController.text.trim(),
          'tipo_evento': _tipoEvento ?? '',
          'fecha_aproximada': _dateController.text,
          'numero_invitados': _guestsController.text,
          'mensaje': _messageController.text,
        };
        final enviado = await _postJson(Uri.base.resolve(_kEnviarEndpoint), {
          ...campos,
          '_replyto': _emailController.text.trim(),
          '_subject': 'Cotización web · ${_nameController.text}',
        }) ||
            await _postJson(Uri.parse('https://formspree.io/f/$_kFormspreeId'), {
              ...campos,
              '_replyto': _emailController.text.trim(),
            });
        if (!enviado) throw Exception('Fallaron ambos servicios');
      }

      trackEvent('generate_lead');
      setState(() {
        _isSent = true;
        _nameController.clear();
        _emailController.clear();
        _phoneController.clear();
        _messageController.clear();
        _dateController.clear();
        _guestsController.clear();
        _tipoEvento = null;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al enviar. Intenta de nuevo.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return Container(
      color: AppTheme.cream,
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? 48 : 80,
        horizontal: isMobile ? 20 : 40,
      ),
      child: isMobile ? _buildMobile(context) : _buildDesktop(context),
    );
  }

  Widget _buildDesktop(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.only(right: 64, top: 8),
            child: _buildInfo(context),
          ),
        ),
        Expanded(
          flex: 3,
          child: _buildFormCard(),
        ),
      ],
    );
  }

  Widget _buildMobile(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfo(context),
        const SizedBox(height: 40),
        _buildFormCard(),
      ],
    );
  }

  Widget _buildInfo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'CONTACTO',
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 2.5,
            color: AppTheme.gold,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Coordinemos\ntu evento',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Container(width: 48, height: 2, color: AppTheme.gold),
        const SizedBox(height: 28),
        const Text(
          'Escríbenos y te responderemos a la brevedad para organizar juntos el evento que imaginas.',
          style: TextStyle(
            fontSize: 14,
            color: AppTheme.muted,
            height: 1.8,
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () {
            trackEvent('contact_click', {'channel': 'whatsapp'});
            launchUrl(Uri.parse('https://wa.me/56997794301'), mode: LaunchMode.externalApplication);
          },
          icon: const FaIcon(FontAwesomeIcons.whatsapp, size: 18, color: Color(0xFF1FAF54)),
          label: const Text('Escríbenos por WhatsApp'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.dark,
            side: const BorderSide(color: AppTheme.gold, width: 1.5),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
        ),
        const SizedBox(height: 32),
        _infoItem(Icons.phone_outlined, '+56 9 9779 4301'),
        const SizedBox(height: 16),
        _infoItem(Icons.email_outlined, 'casonaelcastillo1933@gmail.com'),
        const SizedBox(height: 16),
        _infoItem(Icons.location_on_outlined, 'Calle Larga\nA 5 Minutos Casino Enjoy Santiago'),
      ],
    );
  }

  Widget _buildFormCard() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 560),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE8DDD0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(32),
      child: _isSent ? _buildSuccess() : _buildForm(),
    );
  }

  Widget _buildSuccess() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 16),
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppTheme.gold.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check, color: AppTheme.gold, size: 28),
        ),
        const SizedBox(height: 20),
        const Text(
          'Mensaje enviado',
          style: TextStyle(
            fontSize: 20,
            fontFamily: 'Playfair Display',
            fontWeight: FontWeight.w600,
            color: AppTheme.dark,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Gracias por contactarnos.\nTe responderemos a la brevedad.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.muted, fontSize: 14, height: 1.7),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildForm() {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Envíanos un mensaje',
            style: TextStyle(
              fontSize: 18,
              fontFamily: 'Playfair Display',
              fontWeight: FontWeight.w600,
              color: AppTheme.dark,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.creamAlt,
              borderRadius: BorderRadius.circular(4),
              border: const Border(left: BorderSide(color: AppTheme.gold, width: 3)),
            ),
            child: const Text(
              'Realizamos cotizaciones a partir de 120 invitados.',
              style: TextStyle(fontSize: 13, color: AppTheme.text, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 24),
          if (isMobile) ...[
            _field('Nombre', _nameController),
            const SizedBox(height: 16),
            _field('Celular', _phoneController, isPhone: true),
            const SizedBox(height: 16),
            _field('Correo electrónico', _emailController, isEmail: true),
            const SizedBox(height: 16),
            _tipoEventoField(),
            const SizedBox(height: 16),
            _dateField(),
            const SizedBox(height: 16),
            _field('N° de invitados (aprox.)', _guestsController, isNumber: true, required: false),
          ] else ...[
            Row(
              children: [
                Expanded(child: _field('Nombre', _nameController)),
                const SizedBox(width: 16),
                Expanded(child: _field('Celular', _phoneController, isPhone: true)),
              ],
            ),
            const SizedBox(height: 16),
            _field('Correo electrónico', _emailController, isEmail: true),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(flex: 2, child: _tipoEventoField()),
                const SizedBox(width: 16),
                Expanded(child: _dateField()),
                const SizedBox(width: 16),
                Expanded(child: _field('N° de invitados (aprox.)', _guestsController, isNumber: true, required: false)),
              ],
            ),
          ],
          const SizedBox(height: 20),
          _field('Mensaje', _messageController, isLong: true),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _submitForm,
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.gold),
              child: _isLoading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('ENVIAR SOLICITUD', style: TextStyle(letterSpacing: 1.5)),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: AppTheme.cream,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: Color(0xFFE0D5C5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: Color(0xFFE0D5C5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: AppTheme.gold, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 10,
          letterSpacing: 1.5,
          fontWeight: FontWeight.w700,
          color: AppTheme.muted,
        ),
      ),
    );
  }

  Widget _tipoEventoField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Tipo de evento'),
        DropdownButtonFormField<String>(
          initialValue: _tipoEvento,
          isExpanded: true,
          style: const TextStyle(fontSize: 14, color: AppTheme.text),
          decoration: _fieldDecoration(),
          hint: const Text('Selecciona', style: TextStyle(fontSize: 14, color: AppTheme.muted)),
          items: _kTiposEvento
              .map((tipo) => DropdownMenuItem(value: tipo, child: Text(tipo, overflow: TextOverflow.ellipsis)))
              .toList(),
          onChanged: (value) => setState(() => _tipoEvento = value),
        ),
      ],
    );
  }

  Widget _dateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Fecha aproximada'),
        TextFormField(
          controller: _dateController,
          readOnly: true,
          onTap: _pickDate,
          style: const TextStyle(fontSize: 14, color: AppTheme.text),
          decoration: _fieldDecoration().copyWith(
            hintText: 'Elegir fecha',
            hintStyle: const TextStyle(fontSize: 14, color: AppTheme.muted),
            suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18, color: AppTheme.muted),
          ),
        ),
      ],
    );
  }

  Widget _field(String label, TextEditingController controller,
      {bool isEmail = false, bool isPhone = false, bool isLong = false, bool isNumber = false, bool required = true}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        TextFormField(
          controller: controller,
          maxLines: isLong ? 5 : 1,
          keyboardType: isPhone
              ? TextInputType.phone
              : (isNumber ? TextInputType.number : (isEmail ? TextInputType.emailAddress : TextInputType.text)),
          inputFormatters: isNumber
              ? [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)]
              : null,
          style: const TextStyle(fontSize: 14, color: AppTheme.text),
          decoration: _fieldDecoration(),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return required ? 'Campo requerido' : null;
            }
            if (isEmail && !_kEmailRe.hasMatch(value.trim())) return 'Correo inválido';
            if (isPhone) {
              final digits = value.replaceAll(RegExp(r'\D'), '');
              if (digits.length < 8) return 'Ingresa un celular válido';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _infoItem(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppTheme.gold.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(icon, color: AppTheme.gold, size: 18),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, color: AppTheme.text, height: 1.6),
            ),
          ),
        ),
      ],
    );
  }
}
