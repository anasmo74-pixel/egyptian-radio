import SwiftUI
import UIKit

// MARK: - الأذكار الموسعة والمفضلة والسبحة وبطاقة الدعاء ومتابعة العبادات
//
// كل المحتوى مجاني بالكامل، والنصوص أذكار وأدعية مأثورة معروفة
// بصياغتنا، مع ذكر المصدر أو المناسبة في حقل note حيث يناسب.
// لا روابط خارجية ولا مكتبات؛ الحفظ محلي في UserDefaults فقط.

/// قسم أذكار/أدعية واحد يظهر في قائمة الأقسام.
struct AzkarSection: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let color: Color
    let items: [Dhikr]
}

enum AzkarPlusData {

    // MARK: أذكار النوم

    static let sleep: [Dhikr] = [
        Dhikr("باسمك اللهم أموت وأحيا.", note: "رواه البخاري"),
        Dhikr("اللهم قني عذابك يوم تبعث عبادك.", repeat: 3, note: "رواه أبو داود والترمذي"),
        Dhikr("باسمك ربي وضعت جنبي وبك أرفعه، فإن أمسكت نفسي فارحمها، وإن أرسلتها فاحفظها بما تحفظ به عبادك الصالحين.", note: "متفق عليه"),
        Dhikr("اللهم أسلمت نفسي إليك، وفوضت أمري إليك، ووجهت وجهي إليك، وألجأت ظهري إليك، رغبة ورهبة إليك، لا ملجأ ولا منجا منك إلا إليك، آمنت بكتابك الذي أنزلت، وبنبيك الذي أرسلت.", note: "متفق عليه، واجعله آخر ما تقول"),
        Dhikr("اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ", note: "آية الكرسي، من قالها حين يأوي إلى فراشه لم يزل عليه من الله حافظ حتى يصبح"),
        Dhikr("آمَنَ الرَّسُولُ بِمَا أُنزِلَ إِلَيْهِ مِن رَّبِّهِ وَالْمُؤْمِنُونَ ۚ كُلٌّ آمَنَ بِاللَّهِ وَمَلَائِكَتِهِ وَكُتُبِهِ وَرُسُلِهِ لَا نُفَرِّقُ بَيْنَ أَحَدٍ مِّن رُّسُلِهِ ۚ وَقَالُوا سَمِعْنَا وَأَطَعْنَا ۖ غُفْرَانَكَ رَبَّنَا وَإِلَيْكَ الْمَصِيرُ ۝ لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا ۚ لَهَا مَا كَسَبَتْ وَعَلَيْهَا مَا اكْتَسَبَتْ ۗ رَبَّنَا لَا تُؤَاخِذْنَا إِن نَّسِينَا أَوْ أَخْطَأْنَا ۚ رَبَّنَا وَلَا تَحْمِلْ عَلَيْنَا إِصْرًا كَمَا حَمَلْتَهُ عَلَى الَّذِينَ مِن قَبْلِنَا ۚ رَبَّنَا وَلَا تُحَمِّلْنَا مَا لَا طَاقَةَ لَنَا بِهِ ۖ وَاعْفُ عَنَّا وَاغْفِرْ لَنَا وَارْحَمْنَا ۚ أَنتَ مَوْلَانَا فَانصُرْنَا عَلَى الْقَوْمِ الْكَافِرِينَ", note: "خواتيم سورة البقرة، من قرأهما في ليلة كفتاه"),
        Dhikr("قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ ۝ قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ ۝ قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَٰهِ النَّاسِ ۝ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ", repeat: 3, note: "المعوذات، تنفث في كفيك وتمسح بهما ما استطعت من جسدك"),
        Dhikr("سبحان الله.", repeat: 33, note: "خير لك من خادم، متفق عليه"),
        Dhikr("الحمد لله.", repeat: 33),
        Dhikr("الله أكبر.", repeat: 34),
        Dhikr("اللهم رب السماوات ورب الأرض ورب العرش العظيم، ربنا ورب كل شيء، فالق الحب والنوى، ومنزل التوراة والإنجيل والفرقان، أعوذ بك من شر كل شيء أنت آخذ بناصيته، اللهم أنت الأول فليس قبلك شيء، وأنت الآخر فليس بعدك شيء، وأنت الظاهر فليس فوقك شيء، وأنت الباطن فليس دونك شيء، اقض عنا الدين وأغننا من الفقر.", note: "رواه مسلم"),
        Dhikr("الحمد لله الذي أطعمنا وسقانا وكفانا وآوانا، فكم ممن لا كافي له ولا مؤوي.", note: "رواه مسلم")
    ]

    // MARK: أذكار الاستيقاظ

    static let waking: [Dhikr] = [
        Dhikr("الحمد لله الذي أحيانا بعد ما أماتنا وإليه النشور.", note: "رواه البخاري"),
        Dhikr("لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير، الحمد لله، وسبحان الله، ولا إله إلا الله، والله أكبر، ولا حول ولا قوة إلا بالله.", note: "من قالها إذا استيقظ ليلًا ثم دعا استُجيب له، رواه البخاري"),
        Dhikr("الحمد لله الذي عافاني في جسدي، ورد عليّ روحي، وأذن لي بذكره.", note: "رواه الترمذي"),
        Dhikr("الحمد لله الذي كفاني وآواني، والحمد لله الذي أطعمني وسقاني، والحمد لله الذي منّ عليّ فأفضل، اللهم إني أسألك بعزتك أن تنجني من النار.", note: "رواه أبو داود"),
        Dhikr("إِنَّ فِي خَلْقِ السَّمَاوَاتِ وَالْأَرْضِ وَاخْتِلَافِ اللَّيْلِ وَالنَّهَارِ لَآيَاتٍ لِّأُولِي الْأَلْبَابِ", note: "آل عمران 190، كان النبي ﷺ يقرأ خواتيم آل عمران إذا استيقظ"),
        Dhikr("اللهم إني أسألك علمًا نافعًا، ورزقًا طيبًا، وعملًا متقبلًا.", note: "بعد صلاة الفجر، رواه ابن ماجه"),
        Dhikr("رضيت بالله ربًّا، وبالإسلام دينًا، وبمحمد صلى الله عليه وسلم نبيًّا.", repeat: 3, note: "من قالها حين يصبح وحين يمسي كان حقًّا على الله أن يرضيه يوم القيامة"),
        Dhikr("يا حي يا قيوم، برحمتك أستغيث، أصلح لي شأني كله، ولا تكلني إلى نفسي طرفة عين.", note: "رواه الحاكم وصححه")
    ]

    // MARK: الرقية الشرعية

    static let ruqyah: [Dhikr] = [
        Dhikr("بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝ الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ ۝ الرَّحْمَٰنِ الرَّحِيمِ ۝ مَالِكِ يَوْمِ الدِّينِ ۝ إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ ۝ اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ ۝ صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ", note: "سورة الفاتحة، أعظم رقية"),
        Dhikr("اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ", note: "آية الكرسي"),
        Dhikr("قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ", repeat: 3, note: "سورة الإخلاص"),
        Dhikr("قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِن شَرِّ مَا خَلَقَ ۝ وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ", repeat: 3, note: "سورة الفلق"),
        Dhikr("قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَٰهِ النَّاسِ ۝ مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ", repeat: 3, note: "سورة الناس"),
        Dhikr("بسم الله أرقيك من كل شيء يؤذيك، من شر كل نفس أو عين حاسد، الله يشفيك، بسم الله أرقيك.", note: "رقية جبريل للنبي ﷺ، رواه مسلم"),
        Dhikr("أذهب الباس رب الناس، اشف وأنت الشافي، لا شفاء إلا شفاؤك، شفاء لا يغادر سقمًا.", note: "متفق عليه"),
        Dhikr("أعوذ بكلمات الله التامات من شر ما خلق.", repeat: 3, note: "رواه مسلم"),
        Dhikr("بسم الله الذي لا يضر مع اسمه شيء في الأرض ولا في السماء وهو السميع العليم.", repeat: 3, note: "رواه أبو داود والترمذي"),
        Dhikr("أعوذ بعزة الله وقدرته من شر ما أجد وأحاذر.", repeat: 7, note: "ضع يدك على موضع الألم، رواه مسلم"),
        Dhikr("أسأل الله العظيم رب العرش العظيم أن يشفيك.", repeat: 7, note: "رواه أبو داود والترمذي")
    ]

    // MARK: التسابيح

    static let tasabih: [Dhikr] = [
        Dhikr("سبحان الله وبحمده.", repeat: 100, note: "من قالها في يوم حُطت خطاياه وإن كانت مثل زبد البحر، متفق عليه"),
        Dhikr("سبحان الله العظيم وبحمده.", repeat: 100, note: "رواه أبو داود والترمذي"),
        Dhikr("لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.", repeat: 100, note: "كانت له عدل عشر رقاب وكُتبت له مائة حسنة، متفق عليه"),
        Dhikr("سبحان الله، والحمد لله، ولا إله إلا الله، والله أكبر.", note: "أحب الكلام إلى الله أربع، رواه مسلم"),
        Dhikr("لا حول ولا قوة إلا بالله.", note: "كنز من كنوز الجنة، متفق عليه"),
        Dhikr("سبحان الله وبحمده، سبحان الله العظيم.", note: "كلمتان خفيفتان على اللسان ثقيلتان في الميزان، متفق عليه"),
        Dhikr("اللهم صلِّ وسلم على نبينا محمد.", repeat: 100),
        Dhikr("أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه.", note: "رواه أبو داود والترمذي"),
        Dhikr("يا ذا الجلال والإكرام.", note: "ألظّوا بيا ذا الجلال والإكرام، رواه الترمذي"),
        Dhikr("سبحان الله عدد خلقه، ورضا نفسه، وزنة عرشه، ومداد كلماته.", repeat: 3, note: "رواه مسلم")
    ]

    // MARK: الاستغفار

    static let istighfar: [Dhikr] = [
        Dhikr("أستغفر الله وأتوب إليه.", repeat: 100, note: "كان النبي ﷺ يستغفر في اليوم مائة مرة، رواه مسلم"),
        Dhikr("سيد الاستغفار: اللهم أنت ربي لا إله إلا أنت، خلقتني وأنا عبدك، وأنا على عهدك ووعدك ما استطعت، أعوذ بك من شر ما صنعت، أبوء لك بنعمتك عليّ، وأبوء بذنبي فاغفر لي، فإنه لا يغفر الذنوب إلا أنت.", note: "رواه البخاري"),
        Dhikr("أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه.", note: "من قالها غُفر له وإن فرّ من الزحف، رواه أبو داود والترمذي"),
        Dhikr("رب اغفر لي وتب عليّ، إنك أنت التواب الرحيم.", repeat: 100, note: "كان يُعدّ له في المجلس الواحد مائة مرة، رواه أبو داود والترمذي"),
        Dhikr("اللهم اغفر لي ذنبي كله، دقه وجله، وأوله وآخره، وعلانيته وسره.", note: "رواه مسلم"),
        Dhikr("اللهم اغفر لي خطيئتي وجهلي وإسرافي في أمري وما أنت أعلم به مني، اللهم اغفر لي جدي وهزلي وخطئي وعمدي، وكل ذلك عندي.", note: "متفق عليه"),
        Dhikr("رَبَّنَا ظَلَمْنَا أَنفُسَنَا وَإِن لَّمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ الْخَاسِرِينَ.", note: "الأعراف 23"),
        Dhikr("لَّا إِلَٰهَ إِلَّا أَنتَ سُبْحَانَكَ إِنِّي كُنتُ مِنَ الظَّالِمِينَ.", note: "الأنبياء 87"),
        Dhikr("اللهم إنك عفو تحب العفو فاعف عني.", note: "دعاء ليلة القدر، رواه الترمذي وابن ماجه")
    ]

    // MARK: أدعية شاملة

    static let comprehensiveDuas: [Dhikr] = [
        Dhikr("رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ.", note: "البقرة 201، من أكثر دعاء النبي ﷺ"),
        Dhikr("اللهم إني أسألك من الخير كله عاجله وآجله، ما علمت منه وما لم أعلم، وأعوذ بك من الشر كله عاجله وآجله، ما علمت منه وما لم أعلم، اللهم إني أسألك من خير ما سألك عبدك ونبيك، وأعوذ بك من شر ما عاذ منه عبدك ونبيك، اللهم إني أسألك الجنة وما قرب إليها من قول أو عمل، وأعوذ بك من النار وما قرب إليها من قول أو عمل، وأسألك أن تجعل كل قضاء قضيته لي خيرًا.", note: "رواه ابن ماجه"),
        Dhikr("اللهم أصلح لي ديني الذي هو عصمة أمري، وأصلح لي دنياي التي فيها معاشي، وأصلح لي آخرتي التي فيها معادي، واجعل الحياة زيادة لي في كل خير، واجعل الموت راحة لي من كل شر.", note: "رواه مسلم"),
        Dhikr("اللهم إني أسألك العفو والعافية في الدنيا والآخرة، اللهم إني أسألك العفو والعافية في ديني ودنياي وأهلي ومالي، اللهم استر عوراتي وآمن روعاتي، اللهم احفظني من بين يدي ومن خلفي وعن يميني وعن شمالي ومن فوقي، وأعوذ بعظمتك أن أغتال من تحتي.", note: "رواه أبو داود وابن ماجه"),
        Dhikr("يا مقلب القلوب ثبت قلبي على دينك.", note: "رواه الترمذي"),
        Dhikr("اللهم مصرف القلوب صرف قلوبنا على طاعتك.", note: "رواه مسلم"),
        Dhikr("اللهم آتِ نفسي تقواها، وزكِّها أنت خير من زكاها، أنت وليها ومولاها.", note: "رواه مسلم"),
        Dhikr("اللهم اغفر لي وارحمني واهدني وعافني وارزقني.", note: "رواه مسلم"),
        Dhikr("اللهم إني أعوذ بك من الهم والحزن، والعجز والكسل، والبخل والجبن، وضلع الدين وغلبة الرجال.", note: "رواه البخاري"),
        Dhikr("رَبَّنَا لَا تُزِغْ قُلُوبَنَا بَعْدَ إِذْ هَدَيْتَنَا وَهَبْ لَنَا مِن لَّدُنكَ رَحْمَةً ۚ إِنَّكَ أَنتَ الْوَهَّابُ.", note: "آل عمران 8"),
        Dhikr("اللهم إني أسألك علمًا نافعًا، ورزقًا طيبًا، وعملًا متقبلًا.", note: "رواه ابن ماجه"),
        Dhikr("اللهم إني أعوذ بك من علم لا ينفع، ومن قلب لا يخشع، ومن نفس لا تشبع، ومن دعوة لا يستجاب لها.", note: "رواه مسلم")
    ]

    // MARK: دعاء للمريض

    static let sickDua: [Dhikr] = [
        Dhikr("أسأل الله العظيم رب العرش العظيم أن يشفيك.", repeat: 7, note: "من عاد مريضًا فقالها سبع مرات شفاه الله، رواه أبو داود والترمذي"),
        Dhikr("اللهم رب الناس، أذهب الباس، اشف أنت الشافي، لا شفاء إلا شفاؤك، شفاء لا يغادر سقمًا.", note: "متفق عليه"),
        Dhikr("بسم الله أرقيك من كل شيء يؤذيك، من شر كل نفس أو عين حاسد، الله يشفيك، بسم الله أرقيك.", note: "رواه مسلم"),
        Dhikr("أعوذ بعزة الله وقدرته من شر ما أجد وأحاذر.", repeat: 7, note: "يضع المريض يده على موضع الألم، رواه مسلم"),
        Dhikr("اللهم اشف عبدك، ينكأ لك عدوًّا أو يمشي لك إلى صلاة.", note: "رواه أبو داود"),
        Dhikr("لا بأس، طهور إن شاء الله.", note: "يُقال للمريض عند عيادته، رواه البخاري"),
        Dhikr("رَبِّ إِنِّي مَسَّنِيَ الضُّرُّ وَأَنتَ أَرْحَمُ الرَّاحِمِينَ.", note: "الأنبياء 83، دعاء أيوب عليه السلام"),
        Dhikr("اللهم عافني في بدني، اللهم عافني في سمعي، اللهم عافني في بصري، لا إله إلا أنت.", repeat: 3, note: "رواه أبو داود")
    ]

    // MARK: دعاء للميت

    static let deceasedDua: [Dhikr] = [
        Dhikr("اللهم اغفر له وارحمه وعافه واعف عنه، وأكرم نزله، ووسع مدخله، واغسله بالماء والثلج والبرد، ونقه من الخطايا كما نقيت الثوب الأبيض من الدنس، وأبدله دارًا خيرًا من داره، وأهلًا خيرًا من أهله، وزوجًا خيرًا من زوجه، وأدخله الجنة، وأعذه من عذاب القبر ومن عذاب النار.", note: "دعاء الجنازة، رواه مسلم، ويُذكّر ويؤنّث بحسب الميت"),
        Dhikr("اللهم اغفر لحينا وميتنا، وشاهدنا وغائبنا، وصغيرنا وكبيرنا، وذكرنا وأنثانا، اللهم من أحييته منا فأحيه على الإسلام، ومن توفيته منا فتوفه على الإيمان، اللهم لا تحرمنا أجره ولا تضلنا بعده.", note: "رواه أبو داود والترمذي"),
        Dhikr("اللهم إن فلان بن فلان في ذمتك وحبل جوارك، فقه من فتنة القبر وعذاب النار، وأنت أهل الوفاء والحق، فاغفر له وارحمه إنك أنت الغفور الرحيم.", note: "ضع اسم الميت مكان «فلان»، رواه أبو داود وابن ماجه"),
        Dhikr("اللهم عبدك وابن عبدك وابن أمتك، كان يشهد أن لا إله إلا أنت وأن محمدًا عبدك ورسولك، وأنت أعلم به، اللهم إن كان محسنًا فزد في إحسانه، وإن كان مسيئًا فتجاوز عنه، اللهم لا تحرمنا أجره ولا تفتنا بعده.", note: "رواه مالك"),
        Dhikr("رَبَّنَا اغْفِرْ لَنَا وَلِإِخْوَانِنَا الَّذِينَ سَبَقُونَا بِالْإِيمَانِ وَلَا تَجْعَلْ فِي قُلُوبِنَا غِلًّا لِّلَّذِينَ آمَنُوا رَبَّنَا إِنَّكَ رَءُوفٌ رَّحِيمٌ.", note: "الحشر 10"),
        Dhikr("اللهم اجعل قبره روضة من رياض الجنة، ولا تجعله حفرة من حفر النار.", note: "من حديث رواه الترمذي"),
        Dhikr("إنا لله وإنا إليه راجعون، اللهم أجرني في مصيبتي واخلف لي خيرًا منها.", note: "عند المصيبة، رواه مسلم"),
        Dhikr("اللهم اغفر لي وله، وأعقبني منه عقبى حسنة.", note: "عند وفاة عزيز، رواه مسلم"),
        Dhikr("اللهم اغفر لآبائنا وأمهاتنا وأموات المسلمين أجمعين، وارحمهم رحمة واسعة، وأسكنهم الفردوس الأعلى من الجنة.", note: "دعاء عام للأموات")
    ]

    // MARK: تيسير الأمور وقضاء الحاجة

    static let easeAndNeeds: [Dhikr] = [
        Dhikr("لا إله إلا الله العظيم الحليم، لا إله إلا الله رب العرش العظيم، لا إله إلا الله رب السماوات ورب الأرض ورب العرش الكريم.", note: "دعاء الكرب، متفق عليه"),
        Dhikr("اللهم رحمتك أرجو فلا تكلني إلى نفسي طرفة عين، وأصلح لي شأني كله، لا إله إلا أنت.", note: "دعاء المكروب، رواه أبو داود"),
        Dhikr("يا حي يا قيوم، برحمتك أستغيث، أصلح لي شأني كله، ولا تكلني إلى نفسي طرفة عين.", note: "رواه الحاكم وصححه"),
        Dhikr("لَّا إِلَٰهَ إِلَّا أَنتَ سُبْحَانَكَ إِنِّي كُنتُ مِنَ الظَّالِمِينَ.", note: "لم يدع بها مسلم في شيء قط إلا استجاب الله له، رواه الترمذي"),
        Dhikr("حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ.", note: "آل عمران 173"),
        Dhikr("حسبي الله لا إله إلا هو، عليه توكلت وهو رب العرش العظيم.", repeat: 7, note: "رواه أبو داود"),
        Dhikr("اللهم لا سهل إلا ما جعلته سهلًا، وأنت تجعل الحزن إذا شئت سهلًا.", note: "رواه ابن حبان"),
        Dhikr("رَبِّ اشْرَحْ لِي صَدْرِي ۝ وَيَسِّرْ لِي أَمْرِي ۝ وَاحْلُلْ عُقْدَةً مِّن لِّسَانِي ۝ يَفْقَهُوا قَوْلِي.", note: "طه 25-28"),
        Dhikr("اللهم إني أعوذ بك من الهم والحزن، والعجز والكسل، والبخل والجبن، وضلع الدين وغلبة الرجال.", note: "رواه البخاري"),
        Dhikr("اللهم اكفني بحلالك عن حرامك، وأغنني بفضلك عمن سواك.", note: "لقضاء الدين، رواه الترمذي"),
        Dhikr("اللهم إني عبدك وابن عبدك وابن أمتك، ناصيتي بيدك، ماضٍ فيّ حكمك، عدل فيّ قضاؤك، أسألك بكل اسم هو لك سميت به نفسك، أو أنزلته في كتابك، أو علمته أحدًا من خلقك، أو استأثرت به في علم الغيب عندك، أن تجعل القرآن ربيع قلبي، ونور صدري، وجلاء حزني، وذهاب همي.", note: "دعاء الهم والحزن، رواه أحمد")
    ]

    // MARK: أدعية قصيرة لبطاقة الدعاء

    static let cardDuas: [String] = [
        "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ",
        "يا مقلب القلوب، ثبت قلبي على دينك",
        "اللهم إنك عفو تحب العفو فاعف عني",
        "رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي",
        "اللهم آتِ نفسي تقواها، وزكِّها أنت خير من زكاها",
        "لَّا إِلَٰهَ إِلَّا أَنتَ سُبْحَانَكَ إِنِّي كُنتُ مِنَ الظَّالِمِينَ",
        "اللهم إني أسألك علمًا نافعًا، ورزقًا طيبًا، وعملًا متقبلًا",
        "حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ",
        "اللهم اغفر لي وارحمني واهدني وعافني وارزقني",
        "رب اغفر لي ولوالديّ، رب ارحمهما كما ربياني صغيرًا",
        "اللهم إني أسألك الجنة وأعوذ بك من النار",
        "يا حي يا قيوم، برحمتك أستغيث، أصلح لي شأني كله"
    ]

    // MARK: كل الأقسام (الجديدة + الموجودة أصلًا في AdhkarData)

    static let sections: [AzkarSection] = [
        AzkarSection(id: "morning", title: "أذكار الصباح", symbol: "sunrise.fill",
                     color: Color(red: 0.85, green: 0.55, blue: 0.20), items: AdhkarData.morning),
        AzkarSection(id: "evening", title: "أذكار المساء", symbol: "sunset.fill",
                     color: Color(red: 0.35, green: 0.35, blue: 0.65), items: AdhkarData.evening),
        AzkarSection(id: "afterPrayer", title: "أذكار بعد الصلاة", symbol: "hand.raised.fill",
                     color: Theme.green, items: AdhkarData.afterPrayer),
        AzkarSection(id: "sleep", title: "أذكار النوم", symbol: "moon.zzz.fill",
                     color: Color(red: 0.25, green: 0.30, blue: 0.55), items: sleep),
        AzkarSection(id: "waking", title: "أذكار الاستيقاظ", symbol: "sun.max.fill",
                     color: Color(red: 0.90, green: 0.65, blue: 0.25), items: waking),
        AzkarSection(id: "ruqyah", title: "الرقية الشرعية", symbol: "shield.fill",
                     color: Color(red: 0.10, green: 0.55, blue: 0.55), items: ruqyah),
        AzkarSection(id: "tasabih", title: "التسابيح", symbol: "sparkles",
                     color: Color(red: 0.20, green: 0.60, blue: 0.35), items: tasabih),
        AzkarSection(id: "istighfar", title: "الاستغفار", symbol: "leaf.fill",
                     color: Color(red: 0.45, green: 0.55, blue: 0.75), items: istighfar),
        AzkarSection(id: "comprehensive", title: "أدعية شاملة", symbol: "book.fill",
                     color: Theme.gold, items: comprehensiveDuas),
        AzkarSection(id: "sick", title: "دعاء للمريض", symbol: "cross.case.fill",
                     color: Color(red: 0.75, green: 0.35, blue: 0.40), items: sickDua),
        AzkarSection(id: "deceased", title: "دعاء للميت", symbol: "moon.stars.fill",
                     color: Color(red: 0.40, green: 0.45, blue: 0.50), items: deceasedDua),
        AzkarSection(id: "ease", title: "تيسير الأمور وقضاء الحاجة", symbol: "key.fill",
                     color: Color(red: 0.15, green: 0.50, blue: 0.45), items: easeAndNeeds),
        AzkarSection(id: "duas", title: "أدعية مختارة", symbol: "heart.fill",
                     color: Color(red: 0.65, green: 0.35, blue: 0.55), items: AdhkarData.duas)
    ]
}

// MARK: - المفضلة

/// حفظ نصوص الأذكار/الأدعية المفضلة محليًا في UserDefaults.
final class FavoriteDhikrStore: ObservableObject {
    static let shared = FavoriteDhikrStore()

    private let defaultsKey = "favoriteDhikrTexts"

    @Published private(set) var favorites: [String] = []

    init() {
        favorites = UserDefaults.standard.stringArray(forKey: defaultsKey) ?? []
    }

    func isFavorite(_ text: String) -> Bool {
        favorites.contains(text)
    }

    func toggle(_ text: String) {
        if let index = favorites.firstIndex(of: text) {
            favorites.remove(at: index)
        } else {
            favorites.insert(text, at: 0)
        }
        save()
    }

    func remove(_ text: String) {
        favorites.removeAll { $0 == text }
        save()
    }

    func remove(atOffsets offsets: IndexSet) {
        favorites.remove(atOffsets: offsets)
        save()
    }

    private func save() {
        UserDefaults.standard.set(favorites, forKey: defaultsKey)
    }
}

/// زر نجمة قابل لإعادة الاستخدام في أي مكان يعرض نص ذكر أو دعاء.
struct FavoriteStarButton: View {
    let text: String
    @ObservedObject private var store = FavoriteDhikrStore.shared

    var body: some View {
        Button {
            store.toggle(text)
        } label: {
            Image(systemName: store.isFavorite(text) ? "star.fill" : "star")
                .foregroundStyle(store.isFavorite(text) ? Theme.gold : Color.secondary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(store.isFavorite(text) ? "إزالة من المفضلة" : "إضافة إلى المفضلة")
    }
}

/// شاشة المفضلة: عرض النصوص المحفوظة مع حذف بالسحب ومشاركة.
struct FavoriteDhikrView: View {
    @ObservedObject private var store = FavoriteDhikrStore.shared

    var body: some View {
        Group {
            if store.favorites.isEmpty {
                UnavailableView(
                    title: "لا مفضلة بعد",
                    symbol: "star",
                    message: "اضغط نجمة أي ذكر أو دعاء ليظهر هنا وتجده بسرعة."
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(store.favorites, id: \.self) { text in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(text)
                                .font(.body)
                                .lineSpacing(6)
                                .textSelection(.enabled)
                            HStack(spacing: 20) {
                                FavoriteStarButton(text: text)
                                ShareLink(item: text) {
                                    Image(systemName: "square.and.arrow.up")
                                        .foregroundStyle(Theme.green)
                                }
                                .accessibilityLabel("مشاركة")
                                Spacer()
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        store.remove(atOffsets: offsets)
                    }
                }
            }
        }
        .navigationTitle("المفضلة")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !store.favorites.isEmpty {
                EditButton()
            }
        }
    }
}

// MARK: - قائمة أذكار بعدّادات ونجمة مفضلة

/// نسخة موسعة من DhikrListView الحالية: نفس العدّادات، مع نجمة مفضلة
/// ومشاركة نص لكل عنصر، وشريط تقدم لإتمام القسم.
struct AzkarListView: View {
    let title: String
    let items: [Dhikr]
    let accent: Color

    @State private var remaining: [Int]

    init(title: String, items: [Dhikr], accent: Color = Theme.green) {
        self.title = title
        self.items = items
        self.accent = accent
        _remaining = State(initialValue: items.map(\.repeatCount))
    }

    init(section: AzkarSection) {
        self.init(title: section.title, items: section.items, accent: section.color)
    }

    private var finishedCount: Int {
        zip(items, remaining).filter { item, left in
            item.repeatCount <= 1 || left == 0
        }.count
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("أنجزت \(finishedCount) من \(items.count)")
                            .font(.subheadline.bold())
                            .foregroundStyle(accent)
                        Spacer()
                        if finishedCount == items.count, !items.isEmpty {
                            Label("تم بحمد الله", systemImage: "checkmark.circle.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(Theme.green)
                        }
                    }
                    ProgressView(value: items.isEmpty ? 0
                                 : Double(finishedCount) / Double(items.count))
                        .tint(accent)
                }
                .padding(.vertical, 2)
            }

            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            if let note = item.note {
                                Text(note)
                                    .font(.caption.bold())
                                    .foregroundStyle(Theme.gold)
                            }
                            Text(item.text)
                                .font(.body)
                                .lineSpacing(6)
                                .textSelection(.enabled)
                        }
                        Spacer(minLength: 0)
                        FavoriteStarButton(text: item.text)
                    }

                    HStack(spacing: 16) {
                        if item.repeatCount > 1 {
                            let left = index < remaining.count
                                ? remaining[index] : item.repeatCount
                            Button {
                                if left > 0, index < remaining.count {
                                    remaining[index] = left - 1
                                    if left - 1 == 0 {
                                        UINotificationFeedbackGenerator()
                                            .notificationOccurred(.success)
                                    } else {
                                        UIImpactFeedbackGenerator(style: .light)
                                            .impactOccurred()
                                    }
                                }
                            } label: {
                                Label(left == 0 ? "تم بحمد الله"
                                      : "المتبقي \(left) من \(item.repeatCount)",
                                      systemImage: left == 0 ? "checkmark.circle.fill"
                                      : "hand.tap.fill")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(left == 0 ? Theme.green : accent)
                            }
                            .buttonStyle(.bordered)

                            Button("إعادة") {
                                if index < remaining.count {
                                    remaining[index] = item.repeatCount
                                }
                            }
                            .font(.footnote)
                        }

                        Spacer()

                        ShareLink(item: item.text) {
                            Image(systemName: "square.and.arrow.up")
                                .foregroundStyle(Theme.green)
                        }
                        .accessibilityLabel("مشاركة")
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - مدخل موحد لكل ما في هذا الملف (اختياري للتكامل)

/// قائمة تجمع كل الأقسام والأدوات؛ يمكن وضعها داخل NavigationStack
/// موجود بدل AdhkarView أو بجانبها. لا تشمل أسماء الله الحسنى
/// والتقويم الهجري، فهما خارج هذا الملف.
struct AzkarPlusView: View {
    @ObservedObject private var favorites = FavoriteDhikrStore.shared

    var body: some View {
        List {
            Section("أقسام الأذكار والأدعية") {
                ForEach(AzkarPlusData.sections) { section in
                    NavigationLink {
                        AzkarListView(section: section)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: section.symbol)
                                .font(.body.bold())
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background(section.color, in: RoundedRectangle(cornerRadius: 9))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(section.title)
                                Text("\(section.items.count) ذكرًا ودعاءً")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }

            Section("أدوات يومية") {
                NavigationLink {
                    TasbihView()
                } label: {
                    Label("السبحة الإلكترونية", systemImage: "circle.grid.cross.fill")
                }
                NavigationLink {
                    DuaCardView()
                } label: {
                    Label("بطاقة دعاء للمشاركة", systemImage: "photo.on.rectangle.angled")
                }
                NavigationLink {
                    WorshipTrackerView()
                } label: {
                    Label("متابعة العبادات اليومية", systemImage: "checklist")
                }
                NavigationLink {
                    FavoriteDhikrView()
                } label: {
                    HStack {
                        Label("المفضلة", systemImage: "star.fill")
                        Spacer()
                        if !favorites.favorites.isEmpty {
                            Text("\(favorites.favorites.count)")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("المزيد") {
                NavigationLink {
                    AsmaView()
                } label: {
                    Label("أسماء الله الحسنى ومعانيها", systemImage: "sparkles")
                }
                NavigationLink {
                    HijriCalendarView()
                } label: {
                    Label("التقويم الهجري والمناسبات وعدّاد رمضان", systemImage: "calendar")
                }
            }

            Section("عن التطبيق") {
                VStack(alignment: .leading, spacing: 6) {
                    Label("وقف لله تعالى", systemImage: "moon.stars.fill")
                        .font(.headline)
                        .foregroundStyle(Theme.green)
                    Text("هذا التطبيق وقف لله تعالى، ومجاني بالكامل. لا إعلانات ولا أي طلب دفع، فاستخدمه وشاركه ولك الأجر بإذن الله.")
                        .font(.subheadline)
                }
                .padding(.vertical, 4)
                Button {
                    ReviewPrompt.requestNow()
                } label: {
                    Label("قيّم التطبيق", systemImage: "star.fill")
                }
                Text("تقييمك يساعد التطبيق يظهر لناس أكثر في المتجر، جزاك الله خيرًا.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("الأذكار والأدعية")
    }
}

// MARK: - السبحة الإلكترونية

struct TasbihView: View {
    static let dhikrOptions: [String] = [
        "سبحان الله",
        "الحمد لله",
        "الله أكبر",
        "لا إله إلا الله",
        "أستغفر الله",
        "اللهم صلِّ وسلم على نبينا محمد"
    ]

    @AppStorage("tasbihSelectedDhikr") private var selectedDhikr = "سبحان الله"
    /// الهدف: 33 أو 100، و0 يعني عدًّا مفتوحًا بلا هدف.
    @AppStorage("tasbihGoal") private var goal = 33
    @AppStorage("tasbihDailyTotal") private var dailyTotal = 0
    @AppStorage("tasbihDailyDate") private var dailyDate = ""

    @State private var count = 0

    private var progress: Double {
        guard goal > 0 else { return 0 }
        return min(Double(count) / Double(goal), 1)
    }

    private var goalReached: Bool {
        goal > 0 && count >= goal
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                Picker("الذكر", selection: $selectedDhikr) {
                    ForEach(Self.dhikrOptions, id: \.self) { option in
                        Text(option).tag(option)
                    }
                }
                .pickerStyle(.menu)
                .font(.headline)
                .tint(Theme.green)

                Picker("الهدف", selection: $goal) {
                    Text("33").tag(33)
                    Text("100").tag(100)
                    Text("مفتوح").tag(0)
                }
                .pickerStyle(.segmented)

                Text(selectedDhikr)
                    .font(.title.bold())
                    .foregroundStyle(Theme.green)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 44)

                Button {
                    increment()
                } label: {
                    ZStack {
                        Circle()
                            .fill(LinearGradient(
                                colors: [Theme.green, Theme.green.opacity(0.75)],
                                startPoint: .top, endPoint: .bottom))
                        if goal > 0 {
                            Circle()
                                .stroke(Color.white.opacity(0.25), lineWidth: 8)
                                .padding(10)
                            Circle()
                                .trim(from: 0, to: progress)
                                .stroke(Theme.gold,
                                        style: StrokeStyle(lineWidth: 8, lineCap: .round))
                                .padding(10)
                                .rotationEffect(.degrees(-90))
                                .animation(.easeOut(duration: 0.2), value: progress)
                        }
                        VStack(spacing: 4) {
                            Text("\(count)")
                                .font(.system(size: 64, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text(goal > 0 ? "من \(goal)" : "اضغط للعد")
                                .font(.headline)
                                .foregroundStyle(.white.opacity(0.85))
                        }
                    }
                    .frame(width: 250, height: 250)
                    .shadow(color: Theme.green.opacity(0.35), radius: 14, y: 6)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("عدّ \(selectedDhikr)، العدد الحالي \(count)")

                if goalReached {
                    Label("أتممت هدفك، تقبل الله منك", systemImage: "checkmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(Theme.green)
                }

                HStack(spacing: 16) {
                    Button(role: .destructive) {
                        count = 0
                    } label: {
                        Label("تصفير العدّاد", systemImage: "arrow.counterclockwise")
                    }
                    .buttonStyle(.bordered)

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("مجموع اليوم")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("\(dailyTotal)")
                            .font(.title3.bold())
                            .foregroundStyle(Theme.gold)
                    }
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("السبحة")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { resetDailyIfNewDay() }
        .onChange(of: selectedDhikr) { _ in count = 0 }
    }

    private func increment() {
        resetDailyIfNewDay()
        count += 1
        dailyTotal += 1
        if goal > 0, count == goal {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    private func resetDailyIfNewDay() {
        let today = Self.todayString()
        if dailyDate != today {
            dailyDate = today
            dailyTotal = 0
        }
    }

    static func todayString() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
}

// MARK: - بطاقة دعاء كاملة الشاشة

/// خلفيات متدرجة مرسومة بـSwiftUI فقط، بلا صور خارجية.
private enum DuaCardPalette {
    static let all: [[Color]] = [
        // غروب
        [Color(red: 0.16, green: 0.12, blue: 0.35),
         Color(red: 0.62, green: 0.25, blue: 0.38),
         Color(red: 0.95, green: 0.58, blue: 0.28)],
        // أخضر وذهبي
        [Color(red: 0.03, green: 0.22, blue: 0.16),
         Theme.green,
         Color(red: 0.55, green: 0.48, blue: 0.20)],
        // ليل هادئ
        [Color(red: 0.05, green: 0.10, blue: 0.28),
         Color(red: 0.10, green: 0.28, blue: 0.45),
         Color(red: 0.20, green: 0.50, blue: 0.55)]
    ]
}

/// رسم البطاقة نفسه؛ يُستخدم على الشاشة ويُرسم صورةً للمشاركة.
private struct DuaCardArtwork: View {
    let text: String
    let paletteIndex: Int

    private var colors: [Color] {
        DuaCardPalette.all[abs(paletteIndex) % DuaCardPalette.all.count]
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)

            // دوائر زخرفية هادئة
            Circle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 300, height: 300)
                .offset(x: -140, y: -260)
            Circle()
                .fill(Theme.gold.opacity(0.18))
                .frame(width: 200, height: 200)
                .offset(x: 150, y: 280)
            Circle()
                .stroke(Color.white.opacity(0.15), lineWidth: 1.5)
                .frame(width: 340, height: 340)

            VStack(spacing: 22) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(Theme.gold)

                Text(text)
                    .font(.system(size: 30, weight: .semibold))
                    .lineSpacing(12)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 30)

                Rectangle()
                    .fill(Theme.gold)
                    .frame(width: 70, height: 2)

                Text("راديو مصر · وقف لله تعالى")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(.vertical, 40)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct DuaCardView: View {
    @State private var index = 0
    @State private var renderedImage: Image?

    private var duas: [String] { AzkarPlusData.cardDuas }

    private var currentText: String {
        duas.isEmpty ? "" : duas[index % duas.count]
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            DuaCardArtwork(text: currentText, paletteIndex: index)
                .ignoresSafeArea()
                .gesture(
                    DragGesture(minimumDistance: 40)
                        .onEnded { value in
                            if value.translation.width < -40 {
                                move(by: 1)
                            } else if value.translation.width > 40 {
                                move(by: -1)
                            }
                        }
                )

            VStack(spacing: 14) {
                HStack(spacing: 26) {
                    Button {
                        move(by: -1)
                    } label: {
                        Label("السابق", systemImage: "chevron.right")
                    }
                    Text("\(index + 1) من \(duas.count)")
                        .font(.subheadline.bold())
                    Button {
                        move(by: 1)
                    } label: {
                        Label("التالي", systemImage: "chevron.left")
                    }
                }
                .foregroundStyle(.white)

                HStack(spacing: 26) {
                    FavoriteStarButton(text: currentText)
                        .font(.title3)

                    ShareLink(item: currentText) {
                        Label("مشاركة نص", systemImage: "text.quote")
                    }

                    if let renderedImage {
                        ShareLink(item: renderedImage,
                                  preview: SharePreview("بطاقة دعاء", image: renderedImage)) {
                            Label("مشاركة صورة", systemImage: "photo")
                        }
                    }
                }
                .font(.subheadline.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(Color.black.opacity(0.35), in: Capsule())
            }
            .padding(.bottom, 26)
        }
        .navigationTitle("بطاقة دعاء")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { refreshRenderedImage() }
        .onChange(of: index) { _ in refreshRenderedImage() }
    }

    private func move(by step: Int) {
        guard !duas.isEmpty else { return }
        index = (index + step + duas.count) % duas.count
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    /// رسم البطاقة الحالية صورةً للمشاركة (ImageRenderer، iOS 16+).
    @MainActor
    private func refreshRenderedImage() {
        let renderer = ImageRenderer(
            content: DuaCardArtwork(text: currentText, paletteIndex: index)
                .frame(width: 360, height: 640)
        )
        renderer.scale = 3
        if let uiImage = renderer.uiImage {
            renderedImage = Image(uiImage: uiImage)
        } else {
            renderedImage = nil
        }
    }
}

// MARK: - متابعة العبادات اليومية

struct WorshipTrackerView: View {
    struct Item: Identifiable {
        let id: String
        let title: String
        let symbol: String
    }

    static let items: [Item] = [
        Item(id: "fajr", title: "صلاة الفجر", symbol: "sunrise.fill"),
        Item(id: "dhuhr", title: "صلاة الظهر", symbol: "sun.max.fill"),
        Item(id: "asr", title: "صلاة العصر", symbol: "sun.min.fill"),
        Item(id: "maghrib", title: "صلاة المغرب", symbol: "sunset.fill"),
        Item(id: "isha", title: "صلاة العشاء", symbol: "moon.fill"),
        Item(id: "morningAzkar", title: "أذكار الصباح", symbol: "sun.horizon.fill"),
        Item(id: "eveningAzkar", title: "أذكار المساء", symbol: "moon.stars.fill"),
        Item(id: "quranWird", title: "ورد قرآن", symbol: "book.fill"),
        Item(id: "duha", title: "صلاة الضحى", symbol: "sun.and.horizon.fill"),
        Item(id: "witrQiyam", title: "الوتر / قيام الليل", symbol: "star.fill"),
        Item(id: "charity", title: "صدقة أو عمل خير", symbol: "heart.fill")
    ]

    @AppStorage("worshipTrackerDate") private var storedDate = ""
    /// معرّفات البنود المنجزة مفصولة بفواصل، خاصة بتاريخ storedDate فقط.
    @AppStorage("worshipTrackerDone") private var doneCSV = ""

    private var doneIDs: Set<String> {
        guard storedDate == TasbihView.todayString() else { return [] }
        return Set(doneCSV.split(separator: ",").map(String.init))
    }

    private var doneCount: Int {
        Self.items.filter { doneIDs.contains($0.id) }.count
    }

    private var fraction: Double {
        Self.items.isEmpty ? 0 : Double(doneCount) / Double(Self.items.count)
    }

    private var percent: Int {
        Int((fraction * 100).rounded())
    }

    private var encouragement: String {
        switch percent {
        case 100:
            return "ما شاء الله، أتممت عبادات يومك كلها، تقبل الله منك."
        case 75...99:
            return "قربت تخلص، باقي القليل ويكتمل يومك بإذن الله."
        case 50...74:
            return "أنجزت أكثر من نصف يومك، واصل وربنا يبارك لك."
        case 1...49:
            return "بداية طيبة، خطوة خطوة ويكتمل اليوم بإذن الله."
        default:
            return "يوم جديد وفرصة جديدة، ابدأ بأول عبادة وعلّم عليها هنا."
        }
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 18) {
                    ZStack {
                        Circle()
                            .stroke(Theme.green.opacity(0.15), lineWidth: 10)
                        Circle()
                            .trim(from: 0, to: fraction)
                            .stroke(Theme.green,
                                    style: StrokeStyle(lineWidth: 10, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .animation(.easeOut(duration: 0.3), value: fraction)
                        Text("\(percent)%")
                            .font(.title3.bold())
                            .foregroundStyle(Theme.green)
                    }
                    .frame(width: 92, height: 92)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("أنجزت \(doneCount) من \(Self.items.count) اليوم")
                            .font(.headline)
                        Text(encouragement)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 6)
            }

            Section("بنود اليوم") {
                ForEach(Self.items) { item in
                    let done = doneIDs.contains(item.id)
                    Button {
                        toggle(item)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(done ? Theme.green : Color.secondary)
                            Text(item.title)
                                .foregroundStyle(.primary)
                                .strikethrough(done, color: .secondary)
                            Spacer()
                            Image(systemName: item.symbol)
                                .foregroundStyle(done ? Theme.gold : Color.secondary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(item.title)، \(done ? "منجزة" : "غير منجزة")")
                }
            }
        }
        .navigationTitle("متابعة العبادات")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { resetIfNewDay() }
    }

    private func toggle(_ item: Item) {
        resetIfNewDay()
        var ids = doneIDs
        if ids.contains(item.id) {
            ids.remove(item.id)
        } else {
            ids.insert(item.id)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        doneCSV = ids.sorted().joined(separator: ",")
        if doneCount == Self.items.count {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    private func resetIfNewDay() {
        let today = TasbihView.todayString()
        if storedDate != today {
            storedDate = today
            doneCSV = ""
        }
    }
}
