import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';

import 'package:moftahak/core/constants/navigation.dart';
import 'package:moftahak/features/child_details/cubit/child_details_cubit.dart';
import 'package:moftahak/features/drawing/cubit/add_drawing_cubit.dart';
import 'package:moftahak/features/home/model/child_model.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/custem_elevatedButton_widgets.dart';

class AnalysiImagebyAiScreen extends StatefulWidget {
  final Uint8List? imageBytes;
  final String? imageFilePath;
  final String? childId;
  final ChildModel child;

  const AnalysiImagebyAiScreen({
    super.key,
    this.imageBytes,
    this.imageFilePath,
    this.childId,
    required this.child,
  });

  @override
  State<AnalysiImagebyAiScreen> createState() => _AnalysiImagebyAiScreenState();
}

class _AnalysiImagebyAiScreenState extends State<AnalysiImagebyAiScreen> {
  static const String _modelName = 'gemini-2.5-flash';

  Map<String, dynamic>? _analysis;
  bool _isLoading = false;
  String? _rawText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _analyzeChildEmotion();
      }
    });
  }

  Future<void> _analyzeChildEmotion() async {
    setState(() {
      _isLoading = true;
      _analysis = null;
      _rawText = null;
    });

    final apiKey = dotenv.env['API_KEY'] ?? '';
    if (apiKey.isEmpty) {
      if (!mounted) return;
      setState(() {
        _rawText = 'خطأ: مفتاح API_KEY غير مضبوط في ملف البيئة.';
        _isLoading = false;
      });
      return;
    }

    final model = GenerativeModel(model: _modelName, apiKey: apiKey);
    final child = widget.child;
    final childName = child.name;
    final childGender = child.gender;
    final age = context.read<ChildDetailsCubit>().calculateAge(child.birthDate);

    final promptText = '''
أنت الآن خبير نفسي متخصص في تحليل رسومات الأطفال المتعرضين للصدمات والحروب (مثل PTSD).
سأزودك بصورة رسم طفل فلسطيني من غزة.

المعلومات السياقية (للاستخدام الداخلي في التحليل فقط، ولا تدرجها في الإخراج):
- اسم الطفل: $childName
- عمر الطفل: $age سنة/سنوات
- جنس الطفل: $childGender

المهمة:
قم بتحليل الرسم بناءً على المؤشرات الفنية (الألوان، التكوين، حجم الأشكال، تفاصيل الوجوه والأشخاص، وضعية الجسم، ضغط القلم).
ابدأ "التقييم_الأولي_المهني" بتحية للطفل باسمه (مثال: "أهلاً $childName، رسمك يظهر...").

المخرجات المطلوبة:
أعد النتيجة بصيغة JSON حصراً وباللغة العربية الفصحى دون أي نص إضافي قبل أو بعد {}:
{
  "التقييم_الأولي_المهني": "ملخص شامل في جملة واحدة.",
  "المؤشرات_الفنية_المرصودة": ["حدد 3 إلى 5 مؤشرات فنية تم تحليلها."],
  "الاضطرابات_المحتملة": ["حدد الاضطرابات التي قد يشير إليها الرسم."],
  "تنبيه_الحاجة_للتدخل_العاجل": "نعم أو لا"
}
''';

    try {
      final response = await model.generateContent([
        Content.multi([
          TextPart(promptText),
          DataPart('image/jpeg', widget.imageBytes ?? Uint8List(0)),
        ]),
      ]);

      final responseText = response.text;
      if (!mounted) return;

      setState(() {
        _rawText = responseText;
        _analysis = responseText != null ? _extractJson(responseText) : null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _rawText = 'خطأ: فشل الاتصال بالخادم أو مشكلة في مفتاح API: $e';
        _isLoading = false;
      });
    }
  }

  Map<String, dynamic>? _extractJson(String text) {
    final cleaned = text
        .replaceAll(RegExp(r'```json\s*', caseSensitive: false), '')
        .replaceAll('```', '')
        .trim();

    final start = cleaned.indexOf('{');
    final end = cleaned.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) return null;

    final jsonString = cleaned.substring(start, end + 1);

    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is! Map<String, dynamic>) return null;

      final indicators =
          (decoded['المؤشرات_الفنية_المرصودة'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
              const <String>[];
      final disturbances =
          (decoded['الاضطرابات_المحتملة'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
              const <String>[];
      final alert =
          decoded['تنبيه_الحاجة_للتدخل_العاجل']?.toString() ?? 'غير متوفر';

      final descriptionReport =
          '**المؤشرات الفنية المرصودة:**\n- ${indicators.join('\n- ')}\n\n'
          '**الاضطرابات المحتملة:**\n- ${disturbances.join('\n- ')}\n\n'
          '**تنبيه الحاجة لتدخل عاجل:** $alert';

      return {
        'emotion': decoded['التقييم_الأولي_المهني']?.toString() ?? 'غير متوفر',
        'description': descriptionReport,
      };
    } catch (e) {
      debugPrint('JSON Decoding Error: $e');
      return null;
    }
  }

  void _onSaveDrawing(BuildContext context) {
    final analysis = _analysis;
    if (analysis == null) return;

    final drawingFile = File(widget.imageFilePath ?? '');
    context.read<AddDrawingCubit>().addDrawing(
      drawingFile: drawingFile,
      childId: widget.childId ?? '',
      analysis: analysis,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('جارٍ حفظ الرسمة...')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              title: const Text('تحليل الصورة'),
              centerTitle: true,
              elevation: 0,
              automaticallyImplyLeading: false,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => navigateToDrawingWithNavBar(context),
              ),
            ),
            body: BlocConsumer<AddDrawingCubit, AddDrawingState>(
              listener: (context, state) {
                if (state is AddDrawingSuccess) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم حفظ الرسمة بنجاح ✅')),
                  );
                } else if (state is AddDrawingFailure) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.errorMessage)),
                  );
                }
              },
              builder: (context, state) {
                final isSaving = state is AddDrawingLoading;

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 7),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(
                          widget.imageBytes ?? Uint8List(0),
                          height: 320,
                          width: double.infinity,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_analysis != null)
                        SizedBox(
                          width: double.infinity,
                          child: CustemElevatedbuttonWidgets(
                            textButton: 'حفظ الرسمة',
                            width: double.infinity,
                            isLoading: isSaving,
                            onPressed: isSaving
                                ? null
                                : () => _onSaveDrawing(context),
                          ),
                        ),
                      const SizedBox(height: 20),
                      if (_analysis != null) ...[
                        _buildResultCard(
                          'التقييم الأولي المهني',
                          _analysis!['emotion'] as String?,
                          maxLines: 5,
                        ),
                        _buildResultCard(
                          'تقرير التحليل المفصّل',
                          _analysis!['description'] as String?,
                          maxLines: 50,
                        ),
                      ],
                      if (!_isLoading && _analysis == null && _rawText != null)
                        Text(
                          'حدث خطأ في قراءة JSON أو API. النص الخام:\n$_rawText',
                          style: const TextStyle(color: Colors.redAccent),
                          textDirection: TextDirection.rtl,
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (_isLoading) const ModalProgressHUD(),
        ],
      ),
    );
  }

  Widget _buildResultCard(String title, String? value, {int maxLines = 4}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.textField,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.indigo,
              fontWeight: FontWeight.w600,
            ),
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 6),
          Text(
            value ?? 'غير متوفر',
            style: const TextStyle(
              fontSize: 15,
              height: 1.6,
              color: Colors.black87,
            ),
            textDirection: TextDirection.rtl,
            maxLines: maxLines,
            overflow: TextOverflow.clip,
          ),
        ],
      ),
    );
  }
}

Future<Uint8List?> pickImage({required ImageSource source}) async {
  final picker = ImagePicker();
  final file = await picker.pickImage(source: source);
  if (file == null) return null;
  return file.readAsBytes();
}

class ModalProgressHUD extends StatelessWidget {
  const ModalProgressHUD({super.key});

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
      child: Scaffold(
        backgroundColor: Colors.black.withValues(alpha: 0.3),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
              SizedBox(height: 10),
              Text(
                'الرجاء الانتظار لحظات',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                textDirection: TextDirection.rtl,
              ),
            ],
          ),
        ),
      ),
    );
  }
}