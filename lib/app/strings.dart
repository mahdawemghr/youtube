import 'package:flutter/widgets.dart';

/// English text is the key; only Arabic needs a table.
extension Strings on BuildContext {
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';

  String tr(String english) => isArabic ? _arabic[english] ?? english : english;

  String views(int n) => isArabic ? '${_short(n)} مشاهدة' : '${_short(n)} views';

  String subscribers(int n) => isArabic ? '${_short(n)} مشترك' : '${_short(n)} subscribers';

  String ago(DateTime date) {
    final diff = DateTime.now().difference(date);
    final (n, unit, arabic) = diff.inDays >= 365
        ? (diff.inDays ~/ 365, 'year', 'سنة')
        : diff.inDays >= 30
            ? (diff.inDays ~/ 30, 'month', 'شهر')
            : diff.inDays >= 1
                ? (diff.inDays, 'day', 'يوم')
                : diff.inHours >= 1
                    ? (diff.inHours, 'hour', 'ساعة')
                    : (diff.inMinutes, 'minute', 'دقيقة');
    if (n < 1) return tr('Just now');
    return isArabic ? 'قبل $n $arabic' : '$n $unit${n == 1 ? '' : 's'} ago';
  }
}

String _short(int n) {
  String trim(double v) => v.toStringAsFixed(v >= 100 ? 0 : 1).replaceAll('.0', '');
  if (n < 1000) return '$n';
  return n < 1000000 ? '${trim(n / 1000)}K' : '${trim(n / 1000000)}M';
}

const _arabic = <String, String>{
  'Home': 'الرئيسية',
  'Subscriptions': 'الاشتراكات',
  'Library': 'المكتبة',
  'All': 'الكل',
  'Films': 'أفلام',
  'Animation': 'رسوم متحركة',
  'Trailers': 'إعلانات',
  'Clips': 'مقاطع',
  'My uploads': 'فيديوهاتي',
  'Search': 'بحث',
  'Recent searches': 'عمليات البحث الأخيرة',
  'No results': 'لا توجد نتائج',
  'Notifications': 'الإشعارات',
  'Settings': 'الإعدادات',
  'Subscribe': 'اشتراك',
  'Subscribed': 'مشترك',
  'Share': 'مشاركة',
  'Save': 'حفظ',
  'Download': 'تنزيل',
  'Downloaded': 'تم التنزيل',
  'Downloads': 'التنزيلات',
  'Download quality': 'جودة التنزيل',
  'Remove download': 'حذف التنزيل',
  'Cancel download': 'إلغاء التنزيل',
  'Download failed': 'فشل التنزيل',
  'Retry': 'إعادة المحاولة',
  'This video could not be played. Check your connection.': 'تعذّر تشغيل الفيديو. تحقق من الاتصال.',
  'Comments': 'التعليقات',
  'Add a comment': 'أضف تعليقاً',
  'No comments yet': 'لا توجد تعليقات بعد',
  'Delete': 'حذف',
  'Up next': 'التالي',
  'Quality': 'الجودة',
  'Speed': 'السرعة',
  'Original': 'الأصلية',
  'Pop-up': 'نافذة عائمة',
  'History': 'السجل',
  'Liked videos': 'الفيديوهات المعجب بها',
  'Watch later': 'المشاهدة لاحقاً',
  'Playlists': 'قوائم التشغيل',
  'New playlist': 'قائمة جديدة',
  'Name': 'الاسم',
  'Create': 'إنشاء',
  'Cancel': 'إلغاء',
  'Save to': 'حفظ في',
  'Add to queue': 'إضافة إلى قائمة الانتظار',
  'Play all': 'تشغيل الكل',
  'Delete playlist': 'حذف القائمة',
  'Clear history': 'مسح السجل',
  'Nothing here yet': 'لا يوجد شيء بعد',
  'Subscribe to a channel and its videos show up here.': 'اشترك في قناة لتظهر فيديوهاتها هنا.',
  'Upload a video': 'رفع فيديو',
  'Title': 'العنوان',
  'Delete upload': 'حذف الفيديو',
  'Switch account': 'تبديل الحساب',
  'Add profile': 'إضافة حساب',
  'Demo profiles stay on this phone.': 'الحسابات التجريبية محفوظة على هذا الهاتف.',
  'Appearance': 'المظهر',
  'System': 'النظام',
  'Light': 'فاتح',
  'Dark': 'داكن',
  'Language': 'اللغة',
  'Autoplay next video': 'تشغيل التالي تلقائياً',
  'Preferred quality': 'الجودة المفضلة',
  'About': 'حول التطبيق',
  'Video credits': 'حقوق الفيديوهات',
  'Just now': 'الآن',
};
