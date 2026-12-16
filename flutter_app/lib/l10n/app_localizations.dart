import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/locale_provider.dart';

class AppStrings {
  final bool isAr;
  const AppStrings(this.isAr);

  String pick(String ar, String en) => isAr ? ar : en;

  // Brand & Login
  String get defaultPortalName => pick('بوابة طلبات الوجبات', 'Office Meal Delivery');
  String get portalEyebrow => pick('الخدمات الإدارية الداخلية', 'INTERNAL MEAL SERVICES');
  String get loginHeroTitle => pick('نظام طلب وتوصيل الوجبات', 'Unified Meal Ordering Portal');
  String get loginHeroDesc => pick(
        'منصة داخلية موحّدة لطلب الوجبات من المتاجر المعتمدة، مع إشعارات فورية لقسم التوصيل وتجميع تلقائي للأصناف ومتابعة حالة الدفع لكل قسم.',
        'A unified workplace platform for ordering meals from approved shops, with real-time Delivery Department alerts, automatic item aggregation, and department payment tracking.',
      );
  String get loginFeature1 => pick('طلب فوري من عدة متاجر في سلة واحدة', 'Multi-shop ordering in one cart');
  String get loginFeature2 => pick('إشعارات لحظية وتجميع للأصناف لقسم التوصيل', 'Real-time DDU alerts & item totals');
  String get loginFeature3 => pick('متابعة حالة الدفع لكل قسم ولكل موظف', 'Department & user payment tracking');
  String get signInTitle => pick('تسجيل الدخول', 'Sign In');
  String get signInSubtitle => pick(
        'أدخل اسم المستخدم وكلمة المرور للدخول إلى البوابة',
        'Sign in with your company username and password',
      );
  String get username => pick('اسم المستخدم', 'Username');
  String get usernameHint => pick('مثال: user@ssrc.com', 'e.g. user@ssrc.com');
  String get enterUsername => pick('الرجاء إدخال اسم المستخدم', 'Enter your username');
  String get password => pick('كلمة المرور', 'Password');
  String get enterPassword => pick('الرجاء إدخال كلمة المرور', 'Enter your password');
  String get signIn => pick('دخول', 'Sign In');
  String get demoAccounts => pick('حسابات تجريبية', 'Demo Accounts');
  String get tapToFillDemo => pick('اضغط على حساب لتعبئة البيانات:', 'Tap an account to fill credentials:');
  String get serverUrl => pick('عنوان الخادم', 'Server URL');
  String get serverUrlTitle => pick('عنوان الخادم الخلفي', 'Backend Server URL');
  String get serverUrlDesc => pick(
        'أدخل عنوان خادم Node.js لنظام الوجبات (مثال: http://192.168.1.10:3000 على الشبكة المحلية أو http://localhost:3000 محلياً).',
        'Enter the address of your Node.js Meal Delivery server (e.g. http://192.168.1.10:3000 on LAN or http://localhost:3000 locally).',
      );
  String get serverLabel => pick('الخادم:', 'Server:');
  String get otherLangLabel => isAr ? 'EN' : 'العربية';

  // Common actions
  String get cancel => pick('إلغاء', 'Cancel');
  String get save => pick('حفظ', 'Save');
  String get create => pick('إنشاء', 'Create');
  String get edit => pick('تعديل', 'Edit');
  String get delete => pick('حذف', 'Delete');
  String get clear => pick('إفراغ', 'Clear');
  String get refresh => pick('تحديث', 'Refresh');
  String get signOut => pick('تسجيل الخروج', 'Sign Out');
  String get view => pick('عرض', 'View');
  String get all => pick('الكل', 'All');
  String get add => pick('إضافة', 'Add');
  String get total => pick('الإجمالي', 'Total');
  String get notePrefix => pick('ملاحظة:', 'Note:');
  String get search => pick('بحث', 'Search');

  // Roles & Statuses
  String get roleAdmin => pick('مدير النظام', 'Admin');
  String get roleDdu => pick('قسم التوصيل', 'Delivery Dept');
  String get roleEmployee => pick('موظف', 'Employee');
  String get fullPaid => pick('مدفوع بالكامل', 'Full Paid');
  String notFullPaidDetail(int paid, int total) => isAr
      ? 'غير مكتمل الدفع ($paid/$total)'
      : 'Not Full Paid ($paid/$total)';
  String get notFullPaid => pick('غير مدفوع بالكامل', 'Not Full Paid');
  String get paid => pick('مدفوع', 'Paid');
  String get unpaid => pick('غير مدفوع', 'Unpaid');
  String get statusOpen => pick('مفتوحة', 'OPEN');
  String get statusClosed => pick('مغلقة', 'CLOSED');
  String get statusCompleted => pick('مكتملة', 'COMPLETED');
  String get inactive => pick('معطّل', 'Inactive');
  String get hidden => pick('مخفي', 'Hidden');

  // Employee navigation & ordering
  String get navShops => pick('المتاجر', 'Shops');
  String get navMyOrders => pick('طلباتي', 'My Orders');
  String get cart => pick('السلة', 'Cart');
  String get yourOrderCart => pick('سلة الطلبات', 'Your Order Cart');
  String get roundClosedBanner => pick(
        'الطلب مغلق حالياً. يمكنك تصفّح القوائم بانتظار فتح جولة جديدة من قسم التوصيل.',
        'Ordering is currently closed. You can browse menus while waiting for the next round.',
      );
  String get roundClosedMenuBanner => pick(
        'الطلب مغلق حالياً. ستتمكن من إضافة الوجبات فور فتح جولة جديدة.',
        'Ordering is closed right now. Items can be added once the Delivery Department opens a round.',
      );
  String get searchShopsHint => pick(
        'ابحث عن متجر أو وجبة (مثال: فطيرة جبنة، سندويش بطاطا)...',
        'Search shops or meals (e.g. Cheese Pie, Potato Sandwich)...',
      );
  String get matchingMeals => pick('الوجبات المطابقة', 'Matching Meals');
  String get availableShops => pick('المتاجر المتاحة', 'Available Shops');
  String get noShopsFound => pick('لا توجد متاجر مطابقة', 'No shops found');
  String get tryAnotherSearch => pick('جرّب كلمة بحث أخرى أو تحقق لاحقاً.', 'Try another search term or check back later.');
  String inCartCount(int n) => isAr ? '$n في السلة' : '$n in cart';
  String mealsAvailable(int n) => isAr ? '$n وجبة متاحة' : '$n meal${n == 1 ? '' : 's'} available';
  String get viewMenu => pick('عرض القائمة', 'View menu');
  String get browseMealsHint => pick('تصفّح الوجبات وأضفها إلى طلبك', 'Browse meals & add to your order');
  String get noItemsInShop => pick('لا توجد وجبات متاحة في هذا المتجر حالياً.', 'No available items in this shop yet.');
  String viewCartCount(int n) => isAr ? 'عرض السلة ($n عنصر)' : 'View Cart ($n item${n == 1 ? '' : 's'})';
  String itemsCount(int n) => isAr ? '$n عنصر' : '$n item${n == 1 ? '' : 's'}';
  String get cartEmptyTitle => pick('السلة فارغة', 'Your cart is empty');
  String get cartEmptySubtitle => pick(
        'تصفّح المتاجر وأضف الوجبات باستخدام أزرار + و -.',
        'Browse shops and add meals using the + and - buttons.',
      );
  String get roundLabel => pick('الجولة:', 'Round:');
  String get noOpenRound => pick('لا توجد جولة مفتوحة', 'No open ordering round');
  String get eachLabel => pick('للقطعة', 'each');
  String get orderNotesLabel => pick('ملاحظات الطلب (اختياري)', 'Order Notes (optional)');
  String get orderNotesHint => pick('مثال: بدون مخلل، ثوم إضافي...', 'e.g. No pickles, extra garlic sauce...');
  String get submitOrderBtn => pick('إرسال الطلب إلى قسم التوصيل', 'Submit Order to Delivery Dept');
  String get roundClosedBtn => pick('جولة الطلب مغلقة', 'Ordering Round is Closed');
  String get orderSubmittedMsg => pick(
        'تم إرسال الطلب بنجاح وإشعار قسم التوصيل!',
        'Order submitted and sent to the Delivery Department!',
      );
  String get noOrdersYet => pick('لا توجد طلبات بعد', 'No orders yet');
  String get myOrdersEmptySub => pick(
        'ستظهر وجباتك المطلوبة هنا مع تحديث مباشر لحالة الدفع.',
        'Meals you order will appear here with live payment status.',
      );
  String orderNumber(int id) => isAr ? 'طلب #$id' : 'Order #$id';

  // DDU Dashboard
  String get dduTitle => pick('قسم التوصيل', 'Delivery Department');
  String get liveActive => pick('الإشعارات الفورية مفعّلة', 'Live notifications active');
  String get reconnecting => pick('جارٍ إعادة الاتصال...', 'Reconnecting...');
  String get navByItems => pick('حسب الأصناف', 'By Items');
  String get navByPerson => pick('حسب الأشخاص', 'By Person');
  String get navDepartments => pick('الأقسام', 'Departments');
  String get navLiveFeed => pick('البث المباشر', 'Live Feed');
  String get notifications => pick('الإشعارات', 'Notifications');
  String get orderingRounds => pick('جولات الطلب', 'Ordering Rounds');
  String get newRound => pick('جولة جديدة', 'New Round');
  String get openNewRoundTitle => pick('فتح جولة طلب جديدة', 'Open New Ordering Round');
  String autoCloseWarning(String title) => isAr
      ? 'سيتم إغلاق الجولة المفتوحة حالياً "$title" تلقائياً.'
      : 'Current open round "$title" will be closed automatically.';
  String get presetBreakfast => pick('فطور', 'Breakfast');
  String get presetLunch => pick('غداء', 'Lunch');
  String get presetCoffee => pick('استراحة قهوة', 'Coffee Break');
  String get roundTitleField => pick('اسم الجولة', 'Round Title');
  String get roundTitleHint => pick('مثال: جولة الفطور الصباحي', 'e.g. Morning Breakfast');
  String get roundNotesField => pick('ملاحظات / وقت الإغلاق (اختياري)', 'Notes / Deadline (optional)');
  String get roundNotesHint => pick('مثال: تُغلق الطلبات الساعة 10:30 صباحاً', 'e.g. Orders close at 10:30 AM');
  String get openRoundAction => pick('فتح الجولة', 'Open Round');
  String get closeOrdering => pick('إغلاق الطلب', 'Close Ordering');
  String get reopen => pick('إعادة فتح', 'Reopen');
  String get completeRound => pick('إنهاء الجولة', 'Complete');
  String get noRoundSelected => pick('لم يتم اختيار جولة', 'No round selected');
  String get noRoundsYet => pick('لا توجد جولات طلب بعد', 'No ordering rounds yet');
  String get noRoundsSub => pick(
        'افتح أول جولة طلب ليتمكن الموظفون من إرسال وجباتهم.',
        'Open your first round so employees can start ordering meals.',
      );
  String get openFirstRound => pick('فتح أول جولة', 'Open First Round');
  String get metricTotalItems => pick('إجمالي الأصناف', 'Total Items');
  String get metricOrders => pick('الطلبات', 'Orders');
  String get metricPaidTotal => pick('المدفوع / الإجمالي', 'Paid / Total');
  String get metricDeptsPaid => pick('الأقسام المسدّدة', 'Depts Full Paid');

  // DDU By Items
  String get shopPrepTitle => pick('ملخّص التحضير للمتاجر', 'Shop Preparation Summary');
  String get shopPrepSub => pick(
        'الأعداد المجمّعة من جميع الأقسام — اضغط على أي صنف لعرض التفاصيل',
        'Combined totals from all departments — tap an item for breakdown',
      );
  String get shopPrepByDeptSub => pick(
        'تجهيز طلبات كل قسم بشكل منفصل للمتجر — بدون تفاصيل الموظفين',
        'Separate pack per department for shop preparation — no employee details',
      );
  String get byDepartment => pick('حسب القسم', 'By Department');
  String get byShop => pick('حسب المتجر', 'By Shop');
  String get allItems => pick('كل الأصناف', 'All Items');
  String deptPackTotalsLine(int qty, int shopCount) => isAr
      ? '$qty صنف إجمالاً${shopCount > 1 ? ' • $shopCount متاجر' : ''}'
      : '$qty total items${shopCount > 1 ? ' • $shopCount shops' : ''}';
  String get downloadPdf => pick('تحميل PDF', 'Download PDF');
  String get generatingPdf => pick('جارٍ إنشاء PDF...', 'Creating PDF...');
  String get pdfItemCol => pick('الصنف', 'Item');
  String get pdfShopCol => pick('المتجر', 'Shop');
  String pdfSavedMsg(String path) => isAr
      ? 'تم حفظ ملف PDF بنجاح: $path'
      : 'PDF saved successfully: $path';
  String get noItemsInRound => pick('لا توجد أصناف مطلوبة في هذه الجولة بعد', 'No items ordered in this round yet');
  String get noItemsInRoundSub => pick(
        'ستظهر الأعداد المجمّعة من كل الأقسام هنا بشكل فوري.',
        'Aggregated item totals across all departments will appear here live.',
      );
  String shopTotalsLine(int qty, String phone) => isAr
      ? '$qty صنف إجمالاً${phone.isNotEmpty ? ' • هاتف: $phone' : ''}'
      : '$qty total items${phone.isNotEmpty ? ' • Tel: $phone' : ''}';
  String ordersAcrossDepts(int n) => isAr
      ? '$n طلب من الأقسام'
      : '$n order${n == 1 ? '' : 's'} across departments';
  String get deptBreakdown => pick('التوزيع حسب الأقسام:', 'Department Breakdown:');

  // DDU Departments & Payments
  String get noDeptOrdersYet => pick('لا توجد طلبات للأقسام بعد', 'No department orders yet');
  String get noDeptOrdersSub => pick(
        'فور إرسال الموظفين لطلباتهم سيظهر كل قسم مع حالة الدفع الخاصة به هنا.',
        'Once employees place orders, each department and its payment status will appear here.',
      );
  String get selectDepartment => pick('اختر قسماً لعرض تفاصيله', 'Select a department');
  String usersOrdersLine(int users, int orders) => isAr
      ? '$users مستخدم • $orders طلب'
      : '$users user${users == 1 ? '' : 's'} • $orders order${orders == 1 ? '' : 's'}';
  String get paidLabel => pick('المدفوع:', 'Paid:');
  String get dueLabel => pick('متبقي', 'Due');
  String get allSettled => pick('مكتمل الدفع', 'All settled');
  String get deptOrdersNotFound => pick('لم يتم العثور على طلبات هذا القسم', 'Department orders not found');
  String paidUnpaidSummary(int paid, int unpaid) => isAr
      ? '$paid مدفوع • $unpaid غير مدفوع'
      : '$paid paid • $unpaid unpaid';
  String get collectedLabel => pick('المحصّل:', 'Collected:');
  String get remainingLabel => pick('المتبقي:', 'Remaining:');
  String get markWholeDeptPaid => pick('تحديد القسم مدفوعاً بالكامل', 'Mark Whole Dept Paid');
  String get resetDeptUnpaid => pick('إلغاء دفع القسم', 'Reset Dept Unpaid');
  String get usersPaymentStatus => pick('المستخدمون وحالة الدفع', 'Users & Payment Status');
  String get markPaid => pick('تحديد مدفوع', 'Mark Paid');
  String get markUnpaid => pick('تحديد غير مدفوع', 'Mark Unpaid');

  // DDU Live Feed
  String get realtimeNotifications => pick('الإشعارات الفورية', 'Real-Time Notifications');
  String get markAllRead => pick('تحديد الكل كمقروء', 'Mark all read');
  String get noNotificationsYet => pick(
        'ستظهر تنبيهات الطلبات الجديدة هنا لحظة وصولها.',
        'New order alerts will appear here in real time.',
      );
  String allOrdersInRound(String title, int count) => isAr
      ? 'جميع الطلبات في "$title" ($count)'
      : 'All Orders in "$title" ($count)';
  String get noOrdersInRound => pick('لا توجد طلبات في هذه الجولة بعد.', 'No orders placed in this round yet.');

  // Admin Console
  String get adminConsole => pick('لوحة الإدارة', 'Admin Console');
  String get navShopsItems => pick('المتاجر والوجبات', 'Shops & Items');
  String get navUsers => pick('المستخدمون', 'Users');
  String get navOrdersDdu => pick('الطلبات', 'Orders');
  String get navSettings => pick('الإعدادات', 'Settings');
  String get sectionManagement => pick('الإدارة', 'MANAGEMENT');
  String get sectionOperations => pick('التشغيل', 'OPERATIONS');
  String get sectionWorkspace => pick('مساحة العمل', 'WORKSPACE');

  String get addDepartment => pick('إضافة قسم', 'Add Department');
  String get createDepartment => pick('إنشاء قسم جديد', 'Create Department');
  String get editDepartment => pick('تعديل القسم', 'Edit Department');
  String get deleteDepartment => pick('حذف القسم', 'Delete Department');
  String get deptName => pick('اسم القسم', 'Department Name');
  String get deptNameHint => pick('مثال: الهندسة، المالية، الموارد البشرية', 'e.g. Engineering, Marketing');
  String get descriptionOpt => pick('الوصف (اختياري)', 'Description (optional)');
  String deleteDeptConfirm(String name) => isAr
      ? 'هل تريد حذف قسم "$name"؟ سيبقى المستخدمون الحاليون فعّالين بدون قسم.'
      : 'Delete "$name"? Existing users in this department will remain active without a department.';
  String usersCount(int n) => isAr ? '$n مستخدم' : '$n user${n == 1 ? '' : 's'}';

  String get addUser => pick('إضافة مستخدم', 'Add User');
  String get createUser => pick('إنشاء مستخدم', 'Create User');
  String get editUser => pick('تعديل مستخدم', 'Edit User');
  String get deleteUser => pick('حذف مستخدم', 'Delete User');
  String get fullName => pick('الاسم الكامل', 'Full Name');
  String get fullNameHint => pick('مثال: طارق المنصور', 'e.g. Tariq Al-Mansoor');
  String get initialPassword => pick('كلمة المرور الأولية', 'Initial Password');
  String get min4Chars => pick('4 أحرف على الأقل', 'At least 4 characters');
  String get roleLabel => pick('الصلاحية', 'Role');
  String get roleEmployeeDesc => pick('موظف (طلب الوجبات)', 'Employee (Orders meals)');
  String get roleDduDesc => pick('قسم التوصيل (DDU)', 'Delivery Department User (DDU)');
  String get roleAdminDesc => pick('مدير النظام (صلاحيات كاملة)', 'Admin (Full control)');
  String get departmentLabel => pick('القسم', 'Department');
  String get noDepartment => pick('بدون قسم', 'No department');
  String get accountActive => pick('الحساب مفعّل', 'Account Active');
  String get setPasswordTooltip => pick('تعيين / تغيير كلمة المرور', 'Set / Reset Password');
  String setPasswordTitle(String name) => isAr ? 'تعيين كلمة المرور — $name' : 'Set Password — $name';
  String get newPassword => pick('كلمة المرور الجديدة', 'New Password');
  String get updatePassword => pick('تحديث كلمة المرور', 'Update Password');
  String get generatePassword => pick('توليد كلمة مرور', 'Generate Password');
  String get copyPassword => pick('نسخ كلمة المرور', 'Copy Password');
  String get passwordCopied => pick('تم نسخ كلمة المرور', 'Password copied to clipboard');
  String userCreatedMsg(String username) => isAr
      ? 'تم إنشاء المستخدم $username بنجاح'
      : 'User $username created successfully';
  String passwordUpdatedMsg(String username) => isAr
      ? 'تم تحديث كلمة المرور للمستخدم @$username'
      : 'Password updated for @$username';
  String get searchUsersHint => pick(
        'ابحث بالاسم أو اسم المستخدم أو القسم...',
        'Search by name, username, or department...',
      );
  String get employeesFilter => pick('الموظفون', 'Employees');
  String get adminsFilter => pick('المديرون', 'Admins');
  String deleteUserConfirm(String name, String username) => isAr
      ? 'حذف المستخدم $name (@$username) نهائياً؟'
      : 'Permanently delete $name (@$username)?';

  String get addShop => pick('إضافة متجر', 'Add Shop');
  String get createShop => pick('إنشاء متجر', 'Create Shop');
  String get editShop => pick('تعديل المتجر', 'Edit Shop');
  String get deleteShop => pick('حذف المتجر', 'Delete Shop');
  String get shopName => pick('اسم المتجر', 'Shop Name');
  String get shopNameHint => pick('مثال: المخبز الذهبي', 'e.g. Golden Bakery');
  String get categoryLabel => pick('التصنيف', 'Category');
  String get categoryHint => pick('مثال: مخبوزات، سندويشات، مشروبات', 'e.g. Bakery, Sandwiches, Drinks');
  String get phoneForDdu => pick('رقم الهاتف (لمرجع قسم التوصيل)', 'Phone Number (for DDU reference)');
  String get shopIconLabel => pick('أيقونة المتجر', 'Shop Icon');
  String get shopActive => pick('المتجر مفعّل', 'Shop Active');
  String deleteShopConfirm(String name, int itemCount) => isAr
      ? 'حذف المتجر "$name" وجميع وجباته ($itemCount وجبة)؟'
      : 'Delete "$name" and all $itemCount of its menu items?';
  String get addItem => pick('إضافة وجبة', 'Add Item');
  String get addFirstItem => pick('إضافة أول وجبة', 'Add First Item');
  String addItemToShop(String shopName) => isAr ? 'إضافة وجبة إلى $shopName' : 'Add Item to $shopName';
  String editItemInShop(String shopName) => isAr ? 'تعديل وجبة — $shopName' : 'Edit Item — $shopName';
  String get itemName => pick('اسم الوجبة / الصنف', 'Item / Meal Name');
  String get itemNameHint => pick('مثال: فطيرة جبنة، سندويش بطاطا', 'e.g. Cheese Pie, Potato Sandwich');
  String get priceLabel => pick('السعر', 'Price');
  String get menuCategory => pick('فئة القائمة', 'Menu Category');
  String get availableForOrder => pick('متاح للطلب', 'Available for ordering');
  String get unavailable => pick('غير متاح', 'Unavailable');
  String get noMenuItemsYet => pick('لا توجد وجبات مضافة بعد.', 'No menu items yet.');

  String get systemOverview => pick('نظرة عامة على النظام', 'System Overview');
  String get statMeals => pick('الوجبات', 'Meals');
  String get statRounds => pick('الجولات', 'Rounds');
  String get appSettings => pick('إعدادات التطبيق', 'App Settings');
  String get appNameField => pick('اسم التطبيق / الجهة', 'Application / Company Name');
  String get currencyField => pick('رمز العملة', 'Currency Symbol / Prefix');
  String get saveSettings => pick('حفظ الإعدادات', 'Save Settings');
  String get saving => pick('جارٍ الحفظ...', 'Saving...');
  String get settingsSaved => pick('تم حفظ الإعدادات بنجاح', 'Settings updated successfully');

  // Database maintenance & Clear Orders
  String get dbMaintenanceTitle => pick('إدارة قاعدة البيانات والطلبات', 'Database & Orders Maintenance');
  String get dbMaintenanceSub => pick(
        'تفريغ سجل الطلبات والجولات القديمة لتفادي امتلاء قاعدة البيانات (مع الإبقاء على الأقسام والمستخدمين والمتاجر والوجبات).',
        'Clear old orders and rounds to avoid database storage limits (departments, users, shops, and meals are preserved).',
      );
  String get dbPersistentBadge => pick('PostgreSQL • دائمة', 'PostgreSQL • Persistent');
  String get dbEphemeralBadge => pick('SQLite • مؤقتة على السحابة', 'SQLite • Ephemeral on Cloud');
  String get dbEphemeralHint => pick(
        'للحفاظ على البيانات دائماً بعد كل تحديث على Render، أضف متغير DATABASE_URL لقاعدة PostgreSQL مجانية (مثل Neon).',
        'To keep data permanently across Render redeploys, set a free PostgreSQL DATABASE_URL (e.g. Neon) in Render Environment Variables.',
      );
  String get clearClosedOrdersBtn => pick('مسح الجولات المنتهية فقط', 'Clear Closed Rounds Only');
  String get clearAllOrdersBtn => pick('مسح جميع الطلبات', 'Clear All Orders');
  String get clearOrdersConfirmTitle => pick('تأكيد مسح الطلبات', 'Confirm Clear Orders');
  String get clearClosedOrdersConfirm => pick(
        'سيتم حذف الجولات المغلقة والمكتملة وطلباتها فقط. ستبقى الجولة المفتوحة الحالية، ولن يتم مسح الأقسام أو المستخدمين أو المتاجر أو الوجبات.',
        'Delete all closed and completed rounds and their orders? Any open round, departments, users, shops, and meals will stay intact.',
      );
  String get clearAllOrdersConfirm => pick(
        'هل أنت متأكد من مسح جميع الطلبات والجولات والإشعارات؟ لن يتم مسح الأقسام أو المستخدمين أو المتاجر أو الوجبات.',
        'Permanently delete ALL rounds, orders, and notifications? Departments, users, shops, and meals will NOT be deleted.',
      );
  String ordersClearedResult(int orders, int rounds) => isAr
      ? 'تم مسح $orders طلب و$rounds جولة بنجاح'
      : 'Cleared $orders order(s) across $rounds round(s)';

  // Custom-price items
  String get customPriceBadge => pick('سعر حسب الطلب', 'Custom price');
  String get setPriceAction => pick('تحديد السعر', 'Set Price');
  String get customPricePrompt => pick(
        'اختر أو أدخل المبلغ الذي تريد الطلب به:',
        'Choose or enter the amount you want to order:',
      );
  String get customAmountField => pick('المبلغ المطلوب', 'Amount');
  String get enterValidAmount => pick('أدخل مبلغاً صحيحاً أكبر من 0', 'Enter a valid amount greater than 0');
  String get quantityLabel => pick('الكمية', 'Quantity');
  String get addToCart => pick('إضافة للسلة', 'Add to Cart');
  String get customPriceAdminToggle => pick(
        'سعر مفتوح عند الطلب (يحدده المستخدم)',
        'Open price (user sets price when ordering)',
      );
}

extension LocalizationContext on BuildContext {
  AppStrings get tr => AppStrings(watch<LocaleProvider>().isArabic);
  AppStrings get trRead => AppStrings(read<LocaleProvider>().isArabic);
}
