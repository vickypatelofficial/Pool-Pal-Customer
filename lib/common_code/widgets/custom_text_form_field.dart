import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import '../colore_screen.dart';

class CustomTextFormField extends StatefulWidget {
  final TextEditingController? controller;
  final String? heading;
  final String hintText;
  final String? errorText;
  final String? noteText;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLines;
  final int? minLines;
  final bool obscureText;
  final FocusNode? focusNode;
  final Function(String)? onChanged;
  final Function(String)? onSubmitted;
  final String? Function(String?)? validator;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final String? prefixText;
  final TextStyle? prefixStyle;
  final double borderRadius;
  final EdgeInsets contentPadding;
  final TextCapitalization textCapitalization;
  final bool readOnly;
  final VoidCallback? onTap;

  const CustomTextFormField({
    super.key,
    this.controller,
    this.heading,
    this.hintText = '',
    this.errorText,
    this.noteText,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.maxLines = 1,
    this.minLines,
    this.obscureText = false,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.validator,
    this.prefixIcon,
    this.suffixIcon,
    this.prefixText,
    this.prefixStyle,
    this.borderRadius = 20,
    this.contentPadding = const EdgeInsets.symmetric(
      vertical: 18,
      horizontal: 20,
    ),
    this.textCapitalization = TextCapitalization.none,
    this.readOnly = false,
    this.onTap,
  });

  @override
  State<CustomTextFormField> createState() => _CustomTextFormFieldState();
}

class _CustomTextFormFieldState extends State<CustomTextFormField> {
  late FocusNode _internalFocusNode;

  @override
  void initState() {
    super.initState();
    _internalFocusNode = widget.focusNode ?? FocusNode();
  }

  @override
  void dispose() {
    if (widget.focusNode == null) {
      _internalFocusNode.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Heading
        if (widget.heading != null && widget.heading!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              widget.heading!,
              style: GoogleFonts.roboto(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: const Color(0xff1F2937),
                letterSpacing: -0.55,
                height: 1.02,
              ),
            ),
          ),

        // TextFormField
        TextFormField(
          controller: widget.controller,
          keyboardType: widget.keyboardType,
          inputFormatters: widget.inputFormatters,
          maxLines: widget.obscureText ? 1 : widget.maxLines,
          minLines: widget.minLines,
          obscureText: widget.obscureText,
          focusNode: _internalFocusNode,
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onSubmitted,
          validator: widget.validator,
          textCapitalization: widget.textCapitalization,
          readOnly: widget.readOnly,
          onTap: widget.onTap,
          onTapOutside: (event) {
            _internalFocusNode.unfocus();
          },
          style: GoogleFonts.roboto(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: const Color(0xff1F2937),
            height: 1.02,
            letterSpacing: -0.55,
          ),
          decoration: InputDecoration(
            prefix: Text(
              widget.prefixText ?? "",
              style: widget.prefixStyle ??
                  GoogleFonts.roboto(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xff1F2937),
                    height: 1.02,
                    letterSpacing: -0.55,
                  ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
              maxWidth: 100,
              maxHeight: 100,
            ),
            prefixStyle: widget.prefixStyle ??
                GoogleFonts.roboto(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xff1F2937),
                  height: 1.02,
                  letterSpacing: -0.55,
                ),
            prefixIcon: widget.prefixIcon,
            suffixIcon: widget.suffixIcon,
            hintText: widget.hintText,
            hintStyle: GoogleFonts.roboto(
              fontSize: 17,
              fontWeight: FontWeight.w400,
              color: const Color(0xff6B7280),
              height: 1.02,
              letterSpacing: -0.55,
            ),
            contentPadding: widget.contentPadding,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              borderSide: BorderSide(
                color: widget.errorText != null && widget.errorText!.isNotEmpty
                    ? Colors.red
                    : Colors.grey.shade300,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              borderSide: BorderSide(
                color: widget.errorText != null && widget.errorText!.isNotEmpty
                    ? Colors.red
                    : primaryColor,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            errorText: null, // We handle error display below
          ),
        ),

        // Error Text
        if (widget.errorText != null && widget.errorText!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              widget.errorText!,
              style: GoogleFonts.roboto(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.red,
                letterSpacing: -0.55,
                height: 1.02,
              ),
            ),
          ),

        // Note Text
        if (widget.noteText != null && widget.noteText!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              widget.noteText!,
              style: GoogleFonts.roboto(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: Colors.grey.shade600,
                letterSpacing: -0.55,
                height: 1.02,
              ),
            ),
          ),
      ],
    );
  }
}
