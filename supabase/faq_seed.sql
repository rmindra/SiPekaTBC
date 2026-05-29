-- FAQ seed for SiPekaTBC
-- Assumes a table named `faq` with columns: question, answer, keywords.
-- `keywords` is seeded as a text array to match the `_text` column type.

insert into faq (question, answer, keywords) values
  (
    'Apa saja gejala awal TBC?',
    'Gejala awal TBC yang paling sering muncul adalah batuk berdahak lebih dari 2 minggu, demam ringan, keringat malam, nafsu makan menurun, dan berat badan turun. Jika keluhan ini menetap, segera periksa ke fasilitas kesehatan.',
    array['tbc', 'gejala', 'batuk', 'demam', 'keringat malam']
  ),
  (
    'Kapan batuk perlu dicurigai TBC?',
    'Batuk perlu dicurigai TBC jika berlangsung lebih dari 2 minggu, tidak membaik, atau disertai demam, keringat malam, sesak, dan penurunan berat badan. Pemeriksaan dahak dan rontgen biasanya diperlukan untuk memastikan.',
    array['tbc', 'batuk', 'gejala', 'pemeriksaan']
  ),
  (
    'Apakah TBC bisa tanpa batuk?',
    'Bisa. TBC tidak selalu dimulai dengan batuk. Pada sebagian orang, keluhan awal dapat berupa demam ringan, lemas, keringat malam, atau berat badan turun. Namun batuk tetap menjadi gejala yang paling umum.',
    array['tbc', 'gejala', 'batuk', 'demam', 'lemas']
  ),
  (
    'TBC menular lewat apa?',
    'TBC menular melalui percikan udara saat penderita TBC paru yang menular batuk, bersin, atau berbicara. Risiko meningkat bila kontak berlangsung lama di ruangan tertutup dan ventilasi buruk.',
    array['tbc', 'penularan', 'udara', 'batuk', 'bersin']
  ),
  (
    'Apakah TBC menular lewat sentuhan?',
    'Tidak. TBC tidak menular lewat berjabat tangan, berbagi alat makan, atau berpelukan. Penularan utamanya terjadi lewat udara, bukan lewat sentuhan langsung.',
    array['tbc', 'penularan', 'sentuhan', 'udara']
  ),
  (
    'Siapa yang paling berisiko tertular TBC?',
    'Risiko lebih tinggi pada orang yang sering kontak dekat dengan pasien TBC aktif, tinggal di lingkungan padat dan kurang ventilasi, serta orang dengan daya tahan tubuh rendah seperti anak-anak, lansia, dan penderita HIV.',
    array['tbc', 'penularan', 'risiko', 'kontak erat', 'hiv']
  ),
  (
    'Apakah semua batuk lama itu TBC?',
    'Tidak. Batuk lama bisa disebabkan banyak hal seperti infeksi saluran napas, asma, GERD, alergi, atau rokok. Namun bila batuk lebih dari 2 minggu, pemeriksaan TBC tetap perlu dipertimbangkan.',
    array['tbc', 'batuk', 'mitos', 'fakta', 'batuk lama']
  ),
  (
    'Benarkah TBC pasti menurun dari orang tua?',
    'Tidak. TBC bukan penyakit keturunan. TBC adalah penyakit infeksi yang menular dari orang ke orang melalui udara.',
    array['tbc', 'mitos', 'fakta', 'keturunan']
  ),
  (
    'Apakah TBC bisa sembuh total?',
    'Ya, TBC bisa sembuh total jika obat diminum teratur sesuai anjuran tenaga kesehatan sampai tuntas. Yang paling penting adalah disiplin minum obat dan kontrol sesuai jadwal.',
    array['tbc', 'sembuh', 'obat', 'pengobatan', 'mitos', 'fakta']
  ),
  (
    'Bagaimana cara mencegah TBC?',
    'Cegah TBC dengan imunisasi BCG pada bayi, menjaga ventilasi rumah, memakai etika batuk, menutup mulut saat batuk/bersin, memakai masker saat sakit, dan segera memeriksakan diri bila ada gejala.',
    array['tbc', 'pencegahan', 'bcg', 'masker', 'ventilasi']
  ),
  (
    'Apakah vaksin BCG bisa mencegah TBC?',
    'Vaksin BCG membantu melindungi anak dari TBC berat seperti TBC meningitis atau TBC diseminata. Namun vaksin ini tidak memberikan perlindungan penuh terhadap semua bentuk TBC.',
    array['tbc', 'pencegahan', 'bcg', 'vaksin']
  ),
  (
    'Apa yang harus dilakukan jika kontak dengan pasien TBC?',
    'Jika punya kontak erat dengan pasien TBC, segera periksa ke fasilitas kesehatan untuk skrining. Tenaga kesehatan bisa menilai apakah perlu pemeriksaan lanjutan atau terapi pencegahan.',
    array['tbc', 'pencegahan', 'kontak erat', 'skrining']
  );