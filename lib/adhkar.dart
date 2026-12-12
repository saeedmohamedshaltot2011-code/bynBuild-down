import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'store.dart';

class Dhikr {
  final String text;
  final int times;
  const Dhikr(this.text, [this.times = 1]);
}

class Cat {
  final String title;
  final IconData icon;
  final List<Dhikr> items;
  const Cat(this.title, this.icon, this.items);
}

const _kursi =
    'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ وَلَا يَئُودُهُ حِفْظُهُمَا وَهُوَ الْعَلِيُّ الْعَظِيمُ';
const _ikhlas =
    'قُلْ هُوَ اللَّهُ أَحَدٌ، اللَّهُ الصَّمَدُ، لَمْ يَلِدْ وَلَمْ يُولَدْ، وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ';
const _falaq =
    'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ، مِنْ شَرِّ مَا خَلَقَ، وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ، وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ، وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ';
const _nas =
    'قُلْ أَعُوذُ بِرَبِّ النَّاسِ، مَلِكِ النَّاسِ، إِلَٰهِ النَّاسِ، مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ، الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ، مِنَ الْجِنَّةِ وَالنَّاسِ';
const _tahlil =
    'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ';

List<Dhikr> _mornEve(bool m) {
  final w1 = m ? 'أَصْبَحْنَا' : 'أَمْسَيْنَا';
  final w2 = m ? 'أَصْبَحَ' : 'أَمْسَى';
  final w3 = m ? 'أَصْبَحْتُ' : 'أَمْسَيْتُ';
  final day = m ? 'هَذَا الْيَوْمِ' : 'هَذِهِ اللَّيْلَةِ';
  final after = m ? 'بَعْدَهُ' : 'بَعْدَهَا';
  return [
    const Dhikr(_kursi),
    const Dhikr(_ikhlas, 3),
    const Dhikr(_falaq, 3),
    const Dhikr(_nas, 3),
    Dhikr(
        '${w1} وَ${w2} الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، $_tahlil، رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي ${day} وَخَيْرَ مَا ${after}، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي ${day} وَشَرِّ مَا ${after}، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ'),
    Dhikr(m
        ? 'اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ'
        : 'اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ'),
    const Dhikr(
        'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ'),
    Dhikr(
        'اللَّهُمَّ إِنِّي ${w3} أُشْهِدُكَ وَأُشْهِدُ حَمَلَةَ عَرْشِكَ وَمَلَائِكَتَكَ وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَٰهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَكَ، وَأَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُولُكَ',
        4),
    Dhikr(
        'اللَّهُمَّ مَا ${w2} بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ فَمِنْكَ وَحْدَكَ لَا شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ'),
    const Dhikr(
        'اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَٰهَ إِلَّا أَنْتَ',
        3),
    const Dhikr(
        'حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ',
        7),
    const Dhikr(
        'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
        3),
    const Dhikr(
        'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا',
        3),
    const Dhikr(
        'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ، وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ'),
    Dhikr(
        '${w1} عَلَى فِطْرَةِ الْإِسْلَامِ، وَعَلَى كَلِمَةِ الْإِخْلَاصِ، وَعَلَى دِينِ نَبِيِّنَا مُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ، وَعَلَى مِلَّةِ أَبِينَا إِبْرَاهِيمَ حَنِيفًا مُسْلِمًا وَمَا كَانَ مِنَ الْمُشْرِكِينَ'),
    if (!m)
      const Dhikr('أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ', 3),
    const Dhikr('سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 100),
    const Dhikr(_tahlil, 10),
    const Dhikr('أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ', 100),
    const Dhikr('اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ', 10),
  ];
}

final List<Cat> cats = [
  Cat('أذكار الصباح', Icons.wb_sunny_outlined, _mornEve(true)),
  Cat('أذكار المساء', Icons.nights_stay_outlined, _mornEve(false)),
  const Cat('أذكار النوم', Icons.bedtime_outlined, [
    Dhikr('بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا'),
    Dhikr(_kursi),
    Dhikr(
        'آمَنَ الرَّسُولُ بِمَا أُنْزِلَ إِلَيْهِ مِنْ رَبِّهِ وَالْمُؤْمِنُونَ كُلٌّ آمَنَ بِاللَّهِ وَمَلَائِكَتِهِ وَكُتُبِهِ وَرُسُلِهِ لَا نُفَرِّقُ بَيْنَ أَحَدٍ مِنْ رُسُلِهِ وَقَالُوا سَمِعْنَا وَأَطَعْنَا غُفْرَانَكَ رَبَّنَا وَإِلَيْكَ الْمَصِيرُ، لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا لَهَا مَا كَسَبَتْ وَعَلَيْهَا مَا اكْتَسَبَتْ رَبَّنَا لَا تُؤَاخِذْنَا إِنْ نَسِينَا أَوْ أَخْطَأْنَا رَبَّنَا وَلَا تَحْمِلْ عَلَيْنَا إِصْرًا كَمَا حَمَلْتَهُ عَلَى الَّذِينَ مِنْ قَبْلِنَا رَبَّنَا وَلَا تُحَمِّلْنَا مَا لَا طَاقَةَ لَنَا بِهِ وَاعْفُ عَنَّا وَاغْفِرْ لَنَا وَارْحَمْنَا أَنْتَ مَوْلَانَا فَانْصُرْنَا عَلَى الْقَوْمِ الْكَافِرِينَ'),
    Dhikr(_ikhlas, 3),
    Dhikr(_falaq, 3),
    Dhikr(_nas, 3),
    Dhikr(
        'اللَّهُمَّ أَسْلَمْتُ نَفْسِي إِلَيْكَ، وَفَوَّضْتُ أَمْرِي إِلَيْكَ، وَوَجَّهْتُ وَجْهِي إِلَيْكَ، وَأَلْجَأْتُ ظَهْرِي إِلَيْكَ، رَغْبَةً وَرَهْبَةً إِلَيْكَ، لَا مَلْجَأَ وَلَا مَنْجَا مِنْكَ إِلَّا إِلَيْكَ، آمَنْتُ بِكِتَابِكَ الَّذِي أَنْزَلْتَ، وَبِنَبِيِّكَ الَّذِي أَرْسَلْتَ'),
    Dhikr(
        'اللَّهُمَّ بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي، وَبِكَ أَرْفَعُهُ، فَإِنْ أَمْسَكْتَ نَفْسِي فَارْحَمْهَا، وَإِنْ أَرْسَلْتَهَا فَاحْفَظْهَا بِمَا تَحْفَظُ بِهِ عِبَادَكَ الصَّالِحِينَ'),
    Dhikr('اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ', 3),
    Dhikr('سُبْحَانَ اللَّهِ', 33),
    Dhikr('الْحَمْدُ لِلَّهِ', 33),
    Dhikr('اللَّهُ أَكْبَرُ', 34),
  ]),
  const Cat('الاستيقاظ من النوم', Icons.alarm, [
    Dhikr('الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ'),
    Dhikr('الْحَمْدُ لِلَّهِ الَّذِي عَافَانِي فِي جَسَدِي، وَرَدَّ عَلَيَّ رُوحِي، وَأَذِنَ لِي بِذِكْرِهِ'),
  ]),
  const Cat('أذكار بعد الصلاة', Icons.self_improvement, [
    Dhikr('أَسْتَغْفِرُ اللَّهَ', 3),
    Dhikr('اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ'),
    Dhikr('سُبْحَانَ اللَّهِ', 33),
    Dhikr('الْحَمْدُ لِلَّهِ', 33),
    Dhikr('اللَّهُ أَكْبَرُ', 33),
    Dhikr(_tahlil),
    Dhikr(_kursi),
    Dhikr(_ikhlas),
    Dhikr(_falaq),
    Dhikr(_nas),
    Dhikr('اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ'),
  ]),
  const Cat('المنزل والمسجد', Icons.home_outlined, [
    Dhikr('عند دخول المنزل: بِسْمِ اللَّهِ وَلَجْنَا، وَبِسْمِ اللَّهِ خَرَجْنَا، وَعَلَى اللَّهِ رَبِّنَا تَوَكَّلْنَا'),
    Dhikr('عند الخروج من المنزل: بِسْمِ اللَّهِ، تَوَكَّلْتُ عَلَى اللَّهِ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ'),
    Dhikr('بعد الوضوء: أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ'),
    Dhikr('عند دخول المسجد: اللَّهُمَّ افْتَحْ لِي أَبْوَابَ رَحْمَتِكَ'),
    Dhikr('عند الخروج من المسجد: اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنْ فَضْلِكَ'),
  ]),
  const Cat('الطعام والشراب', Icons.restaurant_outlined, [
    Dhikr('قبل الأكل: بِسْمِ اللَّهِ'),
    Dhikr('إذا نسي في أوله: بِسْمِ اللَّهِ أَوَّلَهُ وَآخِرَهُ'),
    Dhikr('بعد الأكل: الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنِي هَذَا، وَرَزَقَنِيهِ مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ'),
  ]),
  const Cat('اللباس والخلاء', Icons.checkroom_outlined, [
    Dhikr('عند لبس الثوب: الْحَمْدُ لِلَّهِ الَّذِي كَسَانِي هَذَا وَرَزَقَنِيهِ مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ'),
    Dhikr('عند دخول الخلاء: بِسْمِ اللَّهِ، اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْخُبُثِ وَالْخَبَائِثِ'),
    Dhikr('عند الخروج من الخلاء: غُفْرَانَكَ'),
  ]),
  const Cat('السفر', Icons.directions_car_outlined, [
    Dhikr('اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ، وَإِنَّا إِلَىٰ رَبِّنَا لَمُنْقَلِبُونَ'),
    Dhikr('اللَّهُمَّ إِنِّي أَعُوذُ بِكَ أَنْ أَضِلَّ أَوْ أُضَلَّ، أَوْ أَزِلَّ أَوْ أُزَلَّ، أَوْ أَظْلِمَ أَوْ أُظْلَمَ، أَوْ أَجْهَلَ أَوْ يُجْهَلَ عَلَيَّ'),
  ]),
  const Cat('الكرب والهم', Icons.favorite_border, [
    Dhikr('لَا إِلَٰهَ إِلَّا اللَّهُ الْعَظِيمُ الْحَلِيمُ، لَا إِلَٰهَ إِلَّا اللَّهُ رَبُّ الْعَرْشِ الْعَظِيمِ، لَا إِلَٰهَ إِلَّا اللَّهُ رَبُّ السَّمَاوَاتِ وَرَبُّ الْأَرْضِ وَرَبُّ الْعَرْشِ الْكَرِيمِ'),
    Dhikr('اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَالْعَجْزِ وَالْكَسَلِ، وَالْبُخْلِ وَالْجُبْنِ، وَضَلَعِ الدَّيْنِ وَغَلَبَةِ الرِّجَالِ'),
    Dhikr('لَا إِلَٰهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ'),
    Dhikr('حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ'),
  ]),
  const Cat('أدعية قرآنية', Icons.auto_stories_outlined, [
    Dhikr('رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ'),
    Dhikr('رَبَّنَا لَا تُزِغْ قُلُوبَنَا بَعْدَ إِذْ هَدَيْتَنَا وَهَبْ لَنَا مِنْ لَدُنْكَ رَحْمَةً إِنَّكَ أَنْتَ الْوَهَّابُ'),
    Dhikr('رَبَّنَا تَقَبَّلْ مِنَّا إِنَّكَ أَنْتَ السَّمِيعُ الْعَلِيمُ'),
    Dhikr('رَبَّنَا ظَلَمْنَا أَنْفُسَنَا وَإِنْ لَمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ الْخَاسِرِينَ'),
    Dhikr('رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي'),
    Dhikr('رَبِّ زِدْنِي عِلْمًا'),
    Dhikr('رَبَّنَا هَبْ لَنَا مِنْ أَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ أَعْيُنٍ وَاجْعَلْنَا لِلْمُتَّقِينَ إِمَامًا'),
    Dhikr('رَبِّ اجْعَلْنِي مُقِيمَ الصَّلَاةِ وَمِنْ ذُرِّيَّتِي رَبَّنَا وَتَقَبَّلْ دُعَاءِ'),
  ]),
];

class AdhkarPage extends StatelessWidget {
  final Store s;
  const AdhkarPage(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('أذكار المسلم'), centerTitle: true),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.1,
        ),
        itemCount: cats.length,
        itemBuilder: (_, i) {
          final c = cats[i];
          return Material(
            color: cs.secondaryContainer.withAlpha(170),
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => AdhkarListPage(s, c))),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(c.icon, size: 36, color: cs.primary),
                    const SizedBox(height: 10),
                    Text(c.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: cs.onSecondaryContainer)),
                    const SizedBox(height: 4),
                    Text('${c.items.length} ذكر',
                        style: TextStyle(fontSize: 12, color: cs.onSecondaryContainer.withAlpha(190))),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class AdhkarListPage extends StatefulWidget {
  final Store s;
  final Cat cat;
  const AdhkarListPage(this.s, this.cat, {super.key});
  @override
  State<AdhkarListPage> createState() => _AdhkarListPageState();
}

class _AdhkarListPageState extends State<AdhkarListPage> {
  late List<int> left;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() => left = [for (final d in widget.cat.items) d.times];

  int get done => left.where((e) => e == 0).length;

  void _tap(int i) {
    if (left[i] == 0) return;
    setState(() => left[i]--);
    final s = widget.s;
    final fin = left[i] == 0;
    if (s.haptic) {
      fin ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
    }
    if (s.soundOn) {
      fin && s.doneSound ? s.sfx.complete(s.volume) : s.sfx.tap(s.soundType, s.volume);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final items = widget.cat.items;
    final all = done == items.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.cat.title),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'إعادة من البداية',
            icon: const Icon(Icons.restart_alt),
            onPressed: () => setState(_reset),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(all ? 'تقبّل الله طاعتك' : 'أنجزت $done من ${items.length}',
                    style: TextStyle(fontWeight: FontWeight.w600, color: cs.primary)),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: done / items.length,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final d = items[i];
                final rem = left[i];
                final fin = rem == 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: fin
                        ? cs.primaryContainer
                        : cs.surfaceContainerHighest.withAlpha(180),
                    borderRadius: BorderRadius.circular(22),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => _tap(i),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          children: [
                            Text(
                              d.text,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 19 * widget.s.textScale,
                                height: 1.9,
                                color: fin ? cs.onPrimaryContainer : cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (fin)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.check_circle, color: cs.primary),
                                  const SizedBox(width: 6),
                                  Text('تم', style: TextStyle(color: cs.primary)),
                                ],
                              )
                            else if (d.times > 1)
                              Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                                decoration: BoxDecoration(
                                  color: cs.primary,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text('المتبقي: $rem من ${d.times}',
                                    style: TextStyle(
                                        color: cs.onPrimary, fontWeight: FontWeight.bold)),
                              )
                            else
                              Text('اضغط عند الانتهاء',
                                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
