import 'dart:async';
import 'dart:typed_data';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class LogicAi extends StatefulWidget {
  const LogicAi({super.key});

  @override
  State<LogicAi> createState() => _LogicAiState();
}

class _LogicAiState extends State<LogicAi> {
  static const int _maxImageBytes = 6 * 1024 * 1024; // 6 MB
  static const Duration _requestTimeout = Duration(seconds: 30);
  static const String _defaultPrompt =
      'حلل رسم الطفل من حيث الألوان والأشكال والرموز الأساسية، واكتب ملخصاً واضحاً ومختصراً بالعربية.';

  // 1. تعريف جميع متغيرات الحالة
  final ImagePicker _picker = ImagePicker();
  final GenerativeModel _geminiModel = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-2.5-flash',
  );

  List<XFile>? _mediaFileList;
  dynamic _pickImageError;
  String? _retrieveDataError;
  String _generatedTextResult = '';
  bool _isLoading = false;

<<<<<<< HEAD
<<<<<<< HEAD
<<<<<<< HEAD
=======
>>>>>>> 6ac8622 (feat(ai): complete gallery picker, lost data recovery, and Gemini analysis)
  @override
  void initState() {
    super.initState();
    _retrieveLostData();
  }

  Future<void> _retrieveLostData() async {
    try {
      final LostDataResponse response = await _picker.retrieveLostData();
      if (response.isEmpty || !mounted) return;

      if (response.files != null && response.files!.isNotEmpty) {
        setState(() {
          _retrieveDataError = null;
          _pickImageError = null;
          _mediaFileList = response.files;
        });
      } else if (response.exception != null) {
        setState(() {
          _retrieveDataError = response.exception!.message;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _retrieveDataError = e.toString();
      });
    }
  }

<<<<<<< HEAD
=======
>>>>>>> f491973 (feat(ai): add gallery image picking and clear picker error states)
=======
>>>>>>> 6ac8622 (feat(ai): complete gallery picker, lost data recovery, and Gemini analysis)
  Future<void> _pickImageFromGallery() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (!mounted) return;
      setState(() {
        _pickImageError = null;
        _retrieveDataError = null;
        _mediaFileList = picked == null ? null : <XFile>[picked];
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _pickImageError = e;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر اختيار الصورة: $e')),
      );
    }
  }

<<<<<<< HEAD
=======
>>>>>>> 36edf9b (feat(ai): implement image validation, timeout, and Gemini analysis)
=======
>>>>>>> f491973 (feat(ai): add gallery image picking and clear picker error states)
  Future<void> _onGenerateButtonPressed() async {
    if (_mediaFileList == null || _mediaFileList!.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء اختيار صورة أولاً.')),
      );
      return;
    }

    final selectedImage = _mediaFileList!.first;
    const myPrompt = '';

    setState(() {
      _isLoading = true;
      _generatedTextResult = 'جاري تحليل الصورة...';
    });

    final generatedText = await generateContentFromImage(
      imageFile: selectedImage,
      textPrompt: myPrompt,
      model: _geminiModel,
    );

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _generatedTextResult = generatedText;
    });
  }

  // 3. دالة build (نظيفة ومرتبة)
  @override
  Widget build(BuildContext context) {
    final errorMessage = _pickImageError ?? _retrieveDataError;

    return Scaffold(
      // ... (AppBar هنا)
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: _isLoading ? null : _pickImageFromGallery,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(
                (_mediaFileList == null || _mediaFileList!.isEmpty)
                    ? 'اختيار صورة من المعرض'
                    : 'تم اختيار: ${_mediaFileList!.first.name}',
              ),
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                'تنبيه اختيار الصورة: $errorMessage',
                style: const TextStyle(color: Colors.redAccent, fontSize: 13),
              ),
            ],
            const SizedBox(height: 12),

            // زر جديد لاستدعاء دالة الذكاء الاصطناعي
            ElevatedButton(
              onPressed: _isLoading ? null : _onGenerateButtonPressed,
              child: _isLoading
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
                  : const Text('أرسل الصورة للتحليل'),
            ),

            const SizedBox(height: 20),

            // لعرض نتيجة الذكاء الاصطناعي
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _generatedTextResult.isEmpty
                    ? 'النتيجة ستظهر هنا.'
                    : _generatedTextResult,
                style: const TextStyle(fontSize: 18),
              ),
            ),

            // ... (باقي تصميم الواجهة، مثل قائمة الإرشادات)
          ],
        ),
      ),
    );
  }

  String _detectMimeType(XFile file) {
    final lower = file.name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<String> generateContentFromImage({
    required XFile imageFile,
    required String textPrompt,
    required GenerativeModel model,
  }) async {
    try {
      final Uint8List imageBytes = await imageFile.readAsBytes();
      if (imageBytes.isEmpty) {
        return 'ملف الصورة فارغ ولا يمكن تحليله.';
      }
      if (imageBytes.length > _maxImageBytes) {
        return 'حجم الصورة كبير جداً، يرجى اختيار صورة أصغر من 6 ميجابايت.';
      }

<<<<<<< HEAD
<<<<<<< HEAD
      final prompt =
      textPrompt.trim().isEmpty ? _defaultPrompt : textPrompt.trim();
=======
      final prompt = textPrompt.trim().isEmpty ? _defaultPrompt : textPrompt.trim();
>>>>>>> 36edf9b (feat(ai): implement image validation, timeout, and Gemini analysis)
=======
      final prompt =
      textPrompt.trim().isEmpty ? _defaultPrompt : textPrompt.trim();
>>>>>>> f491973 (feat(ai): add gallery image picking and clear picker error states)
      final mimeType = _detectMimeType(imageFile);

      final response = await model
          .generateContent([
        Content.multi([
          TextPart(prompt),
          InlineDataPart(mimeType, imageBytes),
        ]),
      ])
          .timeout(_requestTimeout);

      final text = response.text?.trim();
      if (text == null || text.isEmpty) {
        return 'لم يتم إرجاع نص تحليلي من النموذج.';
      }
      return text;
    } on TimeoutException {
      return 'انتهت مهلة الاتصال أثناء تحليل الصورة، حاول مرة أخرى.';
    } on FirebaseAIException catch (e) {
      return 'تعذر إكمال التحليل عبر Firebase AI: ${e.message}';
    } catch (e) {
      return 'حدث خطأ غير متوقع أثناء التحليل: $e';
    }
  }
}

<<<<<<< HEAD
<<<<<<< HEAD
=======







>>>>>>> 36edf9b (feat(ai): implement image validation, timeout, and Gemini analysis)
















// import 'package:firebase_ai/firebase_ai.dart';
// import 'package:flutter/material.dart';
// import 'package:image_picker/image_picker.dart';
//
// class LogicAi extends StatefulWidget {
//   const LogicAi({super.key});
//
//   @override
//   State<LogicAi> createState() => _LogicAiState();
// }
//
// class _LogicAiState extends State<LogicAi> {
//   // 1. تعريف جميع متغيرات الحالة
//   final ImagePicker _picker = ImagePicker();
//   final GenerativeModel _geminiModel = FirebaseAI.googleAI().generativeModel(
//     model: 'gemini-2.5-flash',
//   );
//
//   List<XFile>? _mediaFileList;
//   dynamic _pickImageError;
//   String? _retrieveDataError;
//   String _generatedTextResult = '';
//   bool _isLoading = false;
//
//   void _onGenerateButtonPressed() async {
//     if (_mediaFileList == null || _mediaFileList!.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('الرجاء اختيار صورة أولاً.')),
//       );
//       return;
//     }
//
//     final selectedImage = _mediaFileList!.first;
//     const myPrompt = '';
//     setState(() {
//       _isLoading = true;
//       _generatedTextResult = 'جاري تحليل الصورة...';
//     });
//
//     final generatedText = await generateContentFromImage(
//       imageFile: selectedImage,
//       textPrompt: myPrompt,
//       model: _geminiModel,
//     );
//
//     setState(() {
//       _isLoading = false;
//       _generatedTextResult = generatedText;
//     });
//   }
//
//   // 3. دالة build (نظيفة ومرتبة)
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       // ... (AppBar هنا)
//       body: Padding(
//         padding: const EdgeInsets.all(16.0), // يمكنك ضبط الهامش حسب الحاجة
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.stretch, // لتمديد الأزرار
//           children: <Widget>[
//             // ... (هنا توضع أزرار التقاط وإرفاق الصورة)
//
//             // زر جديد لاستدعاء دالة الذكاء الاصطناعي
//             ElevatedButton(
//               onPressed: _isLoading ? null : _onGenerateButtonPressed,
//               child: _isLoading
//                   ? const CircularProgressIndicator()
//                   : const Text('أرسل الصورة للتحليل'),
//             ),
//
//             const SizedBox(height: 20),
//
//             // لعرض نتيجة الذكاء الاصطناعي
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 border: Border.all(color: Colors.grey),
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: Text(
//                 _generatedTextResult.isEmpty
//                     ? 'النتيجة ستظهر هنا.'
//                     : _generatedTextResult,
//                 style: const TextStyle(fontSize: 18),
//               ),
//             ),
//
//             // ... (باقي تصميم الواجهة، مثل قائمة الإرشادات)
//           ],
//         ),
//       ),
//     );
//   }
//
//   Future generateContentFromImage({
//     required XFile imageFile,
//     required String textPrompt,
//     required GenerativeModel model,
//   }) async {}
// }
//
// // TODO: validate image bytes and network timeout before AI analysis
<<<<<<< HEAD
=======
// TODO: validate image bytes and network timeout before AI analysis
>>>>>>> e2b449b (feat(ai): add validation placeholder to AI logic)
=======
>>>>>>> 36edf9b (feat(ai): implement image validation, timeout, and Gemini analysis)
