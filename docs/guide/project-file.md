[Documentation](../README.md) › User guide › Export tables and import a file

# Export tables and import a file · تصدير الجداول واستيراد ملف

## English

**What it is for:** moving a project's tables to another project, and bringing in a project that lived in Excel, from its JSON file.
**Who sees it:** everyone in the project, from [More info](projects.md#more-info), under **Close project**: **Export tables** works for whoever holds «Export the project file» and **Import a file** for whoever holds «Load a project file»; without it a button stands gray, saying which permission it needs. **Import a file** is gray in a closed project.

| To | Do |
| --- | --- |
| Export the tables | Tap **Export tables**, then save the file or share it. It holds the project's columns, categories, items, accounts, payment methods and suppliers, and no entry. |
| Import a file | Tap **Import a file** and choose the `.json` in the phone's files. The question says what it adds; nothing is removed or changed. Then tap **Import a file**. |
| See what was imported | The bar says what was added, and for a file that carries entries, how many in how many tables, and the report's number. |
| Fix what was refused | Nothing was saved. The list shows each part refused, where it is in the file, and why. Fix the file, then import it again. |

A file that carries entries records and approves them in your name, each on its own date, enters the actual balances and issues the file's report with its number, so the next one follows it. It needs a project with no entries, and that you also hold **Record expenses**, **Pay from any account**, **Approve entries**, **Move money** and **Generate reports**, and see every table.

![The question](images/project-file-confirm.png) ![Imported](images/project-file-loaded.png) ![Refused](images/project-file-refused.png)

| Message | Meaning |
| --- | --- |
| This is not a REDIX project file. | The file chosen is another file, or one of the first version. |
| The file is from a newer version of REDIX. | Update the app's server first. |
| The project already holds entries, so no file can be loaded into it. | A file that carries entries needs a project with none. |

## العربية

**الغرض:** نقل جداول مشروع إلى مشروع آخر، وإدخال مشروع كان في Excel، من ملفه بصيغة JSON.
**من يراه:** كل من في المشروع، من معلومات المشروع تحت **إغلاق المشروع**: يعمل **تصدير الجداول** لمن له «تصدير ملف المشروع» و**استيراد ملف** لمن له «تحميل ملف المشروع»؛ ومن ليست له يرى الزر رمادياً يقول أي صلاحية يحتاج. ويظهر **استيراد ملف** رمادياً في المشروع المغلق.

| لكي | افعل |
| --- | --- |
| تصدّر الجداول | اضغط **تصدير الجداول**، ثم احفظ الملف أو شاركه. فيه أعمدة المشروع وتصنيفاته وبنوده وحساباته وطرق دفعه وموردوه، دون القيود. |
| تستورد ملفاً | اضغط **استيراد ملف** واختر ملف `.json` من ملفات الجوال. يقول السؤال ما يضيفه؛ ولا يُحذف شيء ولا يتغيّر. ثم اضغط **استيراد ملف**. |
| ترى ما استُورد | يقول الشريط ما أُضيف، وكم قيداً في كم جدولاً إن كان في الملف قيود، ورقم التقرير. |
| تصحّح ما رُفض | لم يُحفظ شيء. تعرض القائمة كل ما رُفض، ومكانه في الملف، وسبب رفضه. صحّح الملف ثم استورده مرة أخرى. |

الملف الذي فيه قيود تُسجَّل قيوده وتُعتمد باسمك، كلٌّ بتاريخه، وتُدخل أرصدته الفعلية، ويصدر تقريره برقمه فيليه التقرير التالي. ويحتاج مشروعاً بلا قيود، وأن تكون لك أيضاً **تسجيل المصروفات** و**الصرف من أي حساب** و**اعتماد القيود** و**الحركات المالية** و**يُصدر التقارير**، وترى كل الجداول.

| الرسالة | معناها |
| --- | --- |
| هذا ليس ملف مشروع من REDIX. | الملف المختار ملف آخر، أو من الإصدار الأول. |
| الملف من إصدار أحدث من REDIX. | حدّث خادم التطبيق أولاً. |
| في المشروع قيود، فلا يُحمّل فيه ملف. | الملف الذي فيه قيود يحتاج مشروعاً بلا قيود. |
