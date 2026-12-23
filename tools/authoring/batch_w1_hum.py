"""December 2026, batch 1: history of Kazakhstan, world history, geography, law, reading literacy."""
from lib import T, U

CONST = "Constitution of the Republic of Kazakhstan, adopted 15.03.2026, in force 01.07.2026"
H = "history_kz"
T(H, "hkz_ancient", "medium",
  ("Солтүстік Қазақстандағы Ботай қонысы ғылымға немен танымал?", "Ботай – энеолит дәуірінің қонысы. Мұнда жылқыны қолға үйретудің ең ерте айғақтарының бірі табылған."),
  ("Чем известно науке поселение Ботай в Северном Казахстане?", "Ботай — поселение эпохи энеолита. Здесь найдены одни из самых ранних свидетельств одомашнивания лошади."),
  ("What is the Botai settlement in northern Kazakhstan known for?", "Botai is an Eneolithic settlement with some of the earliest evidence of horse domestication."),
  {"kk": ["Жылқыны қолға үйретудің ерте айғақтарымен", "«Алтын адам» табылуымен", "Ең көне руникалық жазуымен", "Ортағасырлық моншасымен"], "ru": ["Ранними следами одомашнивания лошади", "Находкой «Золотого человека»", "Древнейшей рунической надписью", "Средневековой баней"], "en": ["Early evidence of horse domestication", "The find of the “Golden Man”", "The oldest runic inscription", "A medieval bathhouse"]})
T(H, "hkz_ancient", "easy",
  ("Қазақстан аумағындағы Андронов мәдениеті қай дәуірге жатады?", "Андронов мәдениеті – қола дәуірінің мәдениеті (б.з.д. II мыңжылдық). Тұрғындары мал және егін шаруашылығымен, кен өндірумен айналысқан."),
  ("К какой эпохе относится андроновская культура на территории Казахстана?", "Андроновская культура — культура бронзового века (II тыс. до н. э.). Её носители занимались скотоводством, земледелием и добычей руд."),
  ("To which age does the Andronovo culture in Kazakhstan belong?", "The Andronovo culture belongs to the Bronze Age (2nd millennium BC). Its people herded animals, farmed and mined ore."),
  {"kk": ["Қола дәуірі", "Палеолит", "Мезолит", "Орта ғасырлар"], "ru": ["Бронзовый век", "Палеолит", "Мезолит", "Средневековье"], "en": ["The Bronze Age", "The Palaeolithic", "The Mesolithic", "The Middle Ages"]})
T(H, "hkz_khanate", "medium",
  ("Отандық тарихнамада Қазақ хандығының құрылуы қай жылмен белгіленеді?", "Мұхаммед Хайдар Дулатидің «Тарих-и Рашиди» еңбегіне сүйеніп, хандықтың құрылуы 1465 жылмен белгіленеді; 2015 жылы 550 жылдығы аталып өтті."),
  ("Каким годом в отечественной историографии датируется образование Казахского ханства?", "Опираясь на «Тарих-и Рашиди» Мухаммеда Хайдара Дулати, образование ханства датируют 1465 годом; в 2015 году отметили его 550-летие."),
  ("Which year does Kazakh historiography give for the founding of the Kazakh Khanate?", "Based on Muhammad Haidar Dulati's “Tarikh-i Rashidi”, it is dated to 1465; the 550th anniversary was marked in 2015."),
  ["1465", "1428", "1511", "1580"])
T(H, "hkz_modern", "medium",
  ("Қазақстанда тың және тыңайған жерлерді жаппай игеру қай жылы басталды?", "Тың игеру КОКП Орталық Комитетінің 1954 жылғы ақпан-наурыз пленумының шешімінен кейін басталды."),
  ("В каком году в Казахстане началось массовое освоение целинных и залежных земель?", "Освоение целины началось в 1954 году после решения февральско-мартовского пленума ЦК КПСС."),
  ("In which year did the mass Virgin Lands campaign begin in Kazakhstan?", "The campaign began in 1954 after a decision of the February–March plenum of the CPSU Central Committee."),
  ["1954", "1928", "1945", "1964"])
T(H, "hkz_modern", "advanced",
  ("Семей ядролық полигонында алғашқы кеңестік атом бомбасы қашан сыналды?", "Алғашқы сынақ 1949 жылы 29 тамызда өтті. Полигон 1991 жылы дәл осы күні жабылды, 29 тамыз – Ядролық сынақтарға қарсы халықаралық күн."),
  ("Когда на Семипалатинском полигоне испытали первую советскую атомную бомбу?", "Первое испытание прошло 29 августа 1949 года. В этот же день в 1991 году полигон закрыли, а 29 августа стало Международным днём действий против ядерных испытаний."),
  ("When was the first Soviet atomic bomb tested at the Semipalatinsk site?", "The first test took place on 29 August 1949. The site was closed on the same date in 1991, and 29 August is now the International Day against Nuclear Tests."),
  {"kk": ["1949 жылы 29 тамызда", "1945 жылы 16 шілдеде", "1953 жылы 12 тамызда", "1961 жылы 30 қазанда"], "ru": ["29 августа 1949 года", "16 июля 1945 года", "12 августа 1953 года", "30 октября 1961 года"], "en": ["29 August 1949", "16 July 1945", "12 August 1953", "30 October 1961"]})
T(H, "hkz_modern", "medium",
  ("1916 жылғы ұлт-азаттық көтерілістің Торғайдағы сарбаздарын кім басқарды?", "Торғай көтерілісінің қолбасшысы Амангелді Иманов болды, хан болып Әбдіғапар Жанбосынов сайланды. Жетісуда көтерілісті Бекболат Әшекеев, т.б. бастады."),
  ("Кто командовал повстанцами в Тургае во время национально-освободительного восстания 1916 года?", "Войском тургайских повстанцев командовал Амангельды Иманов, ханом был избран Абдигапар Жанбосынов. В Семиречье одним из вождей был Бекболат Ашекеев."),
  ("Who commanded the rebels in Torgai during the 1916 national liberation uprising?", "Amangeldy Imanov commanded the Torgai rebels, and Abdigapar Zhanbosynov was elected khan. In Zhetysu one of the leaders was Bekbolat Ashekeev."),
  {"kk": ["Амангелді Иманов", "Бекболат Әшекеев", "Сырым Датұлы", "Жанқожа Нұрмұхамедұлы"], "ru": ["Амангельды Иманов", "Бекболат Ашекеев", "Сырым Датов", "Жанкожа Нурмухамедов"], "en": ["Amangeldy Imanov", "Bekbolat Ashekeev", "Syrym Datuly", "Zhankozha Nurmukhamedov"]})
T(H, "hkz_modern", "advanced",
  ("1913 жылдан Орынборда шыққан «Қазақ» газетінің бас редакторы кім болды?", "«Қазақ» газеті 1913–1918 жылдары шықты, редакторы – Ахмет Байтұрсынұлы. Әлихан Бөкейхан мен Міржақып Дулатұлы белсенді авторлары болды."),
  ("Кто был главным редактором газеты «Қазақ», выходившей в Оренбурге с 1913 года?", "Газета «Қазақ» выходила в 1913–1918 годах, её редактором был Ахмет Байтурсынов. Активно печатались Алихан Букейханов и Миржакып Дулатов."),
  ("Who was the chief editor of the newspaper “Qazaq”, published in Orenburg from 1913?", "“Qazaq” appeared in 1913–1918 under the editorship of Akhmet Baitursynuly. Alikhan Bokeikhan and Mirzhaqyp Dulatuly wrote for it regularly."),
  {"kk": ["Ахмет Байтұрсынұлы", "Мұхаметжан Сералин", "Мұстафа Шоқай", "Сәкен Сейфуллин"], "ru": ["Ахмет Байтурсынов", "Мухаметжан Сералин", "Мустафа Шокай", "Сакен Сейфуллин"], "en": ["Akhmet Baitursynuly", "Mukhametzhan Seralin", "Mustafa Shoqai", "Saken Seifullin"]})
T(H, "hkz_modern", "medium",
  ("Ғарышқа ұшқан тұңғыш қазақ кім және ол қашан ұшты?", "Тоқтар Әубәкіров 1991 жылы 2 қазанда Байқоңырдан ұшты. Талғат Мұсабаев ғарышқа алғаш рет 1994 жылы шықты."),
  ("Кто стал первым казахом, полетевшим в космос, и когда это произошло?", "Токтар Аубакиров стартовал с Байконура 2 октября 1991 года. Талгат Мусабаев впервые полетел в космос в 1994 году."),
  ("Who was the first Kazakh in space, and when did he fly?", "Toktar Aubakirov lifted off from Baikonur on 2 October 1991. Talgat Musabayev first flew in 1994."),
  {"kk": ["Тоқтар Әубәкіров, 1991 жылы", "Талғат Мұсабаев, 1994 жылы", "Айдын Айымбетов, 2015 жылы", "Тоқтар Әубәкіров, 1986 жылы"], "ru": ["Токтар Аубакиров, в 1991 году", "Талгат Мусабаев, в 1994 году", "Айдын Аимбетов, в 2015 году", "Токтар Аубакиров, в 1986 году"], "en": ["Toktar Aubakirov, in 1991", "Talgat Musabayev, in 1994", "Aidyn Aimbetov, in 2015", "Toktar Aubakirov, in 1986"]})

W = "world_history"
T(W, "wh_medieval_modern", "medium",
  ("1453 жылы Константинопольді қай мемлекеттің әскері алды?", "Қаланы сұлтан Мехмед II бастаған Осман әскері алды. Бұл Византия империясының соңы болды."),
  ("Войска какого государства взяли Константинополь в 1453 году?", "Город взяла османская армия султана Мехмеда II. Это стало концом Византийской империи."),
  ("Which state's army took Constantinople in 1453?", "The city fell to the Ottoman army of Sultan Mehmed II, which ended the Byzantine Empire."),
  {"kk": ["Осман империясы", "Селжүк мемлекеті", "Мәмлүк сұлтандығы", "Алтын Орда"], "ru": ["Османская империя", "Государство Сельджуков", "Мамлюкский султанат", "Золотая Орда"], "en": ["The Ottoman Empire", "The Seljuk state", "The Mamluk Sultanate", "The Golden Horde"]})
T(W, "wh_ancient", "medium",
  ("Б.з.д. 490 жылғы Марафон шайқасында афиналықтар кімді жеңді?", "Афиналықтар мен платейліктер Дарий I патша жіберген парсы әскерін жеңді. Фермопил мен Саламин шайқастары б.з.д. 480 жылы өтті."),
  ("Кого победили афиняне в Марафонской битве 490 г. до н. э.?", "Афиняне и платейцы разбили персидское войско, посланное царём Дарием I. Битвы при Фермопилах и Саламине были в 480 г. до н. э."),
  ("Whom did the Athenians defeat at the Battle of Marathon in 490 BC?", "The Athenians and Plataeans beat the Persian army sent by Darius I. Thermopylae and Salamis followed in 480 BC."),
  {"kk": ["Парсыларды", "Спарталықтарды", "Македондықтарды", "Римдіктерді"], "ru": ["Персов", "Спартанцев", "Македонян", "Римлян"], "en": ["The Persians", "The Spartans", "The Macedonians", "The Romans"]})
T(W, "wh_medieval_modern", "advanced",
  ("1868 жылы Жапонияда басталған Мэйдзи реставрациясының мәні неде болды?", "Токугава сёгунатының билігі құлап, билік императорға қайтарылды. Содан кейін өнеркәсіпті, армияны, білім беруді жаңғырту реформалары жүрді."),
  ("В чём суть Реставрации Мэйдзи, начавшейся в Японии в 1868 году?", "Сёгунат Токугава пал, власть вернулась к императору. Затем последовали реформы промышленности, армии и образования."),
  ("What was the essence of the Meiji Restoration that began in Japan in 1868?", "The Tokugawa shogunate fell and power returned to the emperor. Reforms of industry, the army and education followed."),
  {"kk": ["Сёгунат құлап, билік императорға оралды, жаңғырту басталды", "Жапония республика болып жарияланды", "Ел шетелдіктерге толық жабылды", "Билік самурай сёгундарына берілді"], "ru": ["Сёгунат пал, власть вернулась к императору, началась модернизация", "Япония была провозглашена республикой", "Страна полностью закрылась для иностранцев", "Власть перешла к сёгунам"], "en": ["The shogunate fell, the emperor regained power and modernisation began", "Japan was declared a republic", "The country closed itself to foreigners completely", "Power passed to the shoguns"]})
T(W, "wh_medieval_modern", "medium",
  ("1861–1865 жылдардағы АҚШ Азамат соғысы кезінде солтүстікті (Одақты) қай президент басқарды?", "Авраам Линкольн 1861 жылдан президент болды; 1863 жылы көтерілісші штаттардағы құлдарды азат ету туралы Жарлық күшіне енді. Джефферсон Дэвис Конфедерацияны басқарды."),
  ("Какой президент возглавлял Север (Союз) во время Гражданской войны в США 1861–1865 годов?", "Авраам Линкольн был президентом с 1861 года; в 1863 году вступила в силу Прокламация об освобождении рабов в мятежных штатах. Джефферсон Дэвис возглавлял Конфедерацию."),
  ("Which president led the North (the Union) in the American Civil War of 1861–1865?", "Abraham Lincoln was president from 1861; his Emancipation Proclamation took effect in 1863. Jefferson Davis led the Confederacy."),
  {"kk": ["Авраам Линкольн", "Джефферсон Дэвис", "Джордж Вашингтон", "Теодор Рузвельт"], "ru": ["Авраам Линкольн", "Джефферсон Дэвис", "Джордж Вашингтон", "Теодор Рузвельт"], "en": ["Abraham Lincoln", "Jefferson Davis", "George Washington", "Theodore Roosevelt"]})
T(W, "wh_medieval_modern", "advanced",
  ("Бірінші апиын соғысын аяқтаған 1842 жылғы Нанкин шарты бойынша Ұлыбритания Қытайдан қай аумақты алды?", "Нанкин шарты Гонконг аралын Ұлыбританияға берді және бес портты саудаға ашты. Гонконг Қытайға 1997 жылы қайтарылды."),
  ("Какую территорию Великобритания получила от Китая по Нанкинскому договору 1842 года, завершившему первую Опиумную войну?", "По Нанкинскому договору к Великобритании отошёл остров Гонконг, для торговли открыли пять портов. Китаю Гонконг вернули в 1997 году."),
  ("Which territory did Britain gain from China under the 1842 Treaty of Nanjing, which ended the First Opium War?", "The treaty ceded Hong Kong Island to Britain and opened five ports to trade. Hong Kong was returned to China in 1997."),
  {"kk": ["Гонконг", "Макао", "Тайвань", "Шанхай"], "ru": ["Гонконг", "Макао", "Тайвань", "Шанхай"], "en": ["Hong Kong", "Macau", "Taiwan", "Shanghai"]})
T(W, "wh_contemporary", "medium",
  ("Кеңестік Ресейде жаңа экономикалық саясатқа (НЭП) көшу нені білдірді?", "1921 жылы азық-түлік салғырты азық-түлік салығымен алмастырылып, жеке сауда мен ұсақ кәсіпорындарға рұқсат берілді. Ірі өнеркәсіп мемлекет қолында қалды."),
  ("Что означал переход к новой экономической политике (НЭП) в Советской России?", "В 1921 году продразвёрстку заменили продналогом, разрешили частную торговлю и мелкие предприятия. Крупная промышленность осталась у государства."),
  ("What did the switch to the New Economic Policy (NEP) mean in Soviet Russia?", "In 1921 grain requisitioning was replaced by a tax in kind, and private trade and small businesses were allowed. Large industry stayed in state hands."),
  {"kk": ["Салғыртты салықпен алмастыру және жеке саудаға рұқсат беру", "Шаруаларды жаппай ұжымдастыру", "Ақшаны толық жою", "Ірі зауыттарды шетелдіктерге сату"], "ru": ["Замену продразвёрстки налогом и разрешение частной торговли", "Сплошную коллективизацию крестьян", "Полную отмену денег", "Продажу крупных заводов иностранцам"], "en": ["Replacing requisitioning with a tax and allowing private trade", "Full collectivisation of the peasants", "The complete abolition of money", "The sale of large factories to foreigners"]})
T(W, "wh_contemporary", "medium",
  ("1948 жылы басталған Маршалл жоспарының мақсаты қандай болды?", "АҚШ-тың бұл бағдарламасы соғыстан қираған Батыс Еуропа экономикасын қалпына келтіруге көмектесіп, коммунизм ықпалын тежеуді көздеді."),
  ("Какова была цель плана Маршалла, начатого в 1948 году?", "Эта программа США помогала восстановить разрушенную войной экономику Западной Европы и должна была сдержать влияние коммунизма."),
  ("What was the aim of the Marshall Plan, launched in 1948?", "This US programme helped rebuild the war-damaged economies of Western Europe and was meant to limit communist influence."),
  {"kk": ["Батыс Еуропа экономикасын қалпына келтіру", "Германияны төрт аймаққа бөлу", "Біріккен Ұлттар Ұйымын құру", "Африка елдеріне тәуелсіздік беру"], "ru": ["Восстановление экономики Западной Европы", "Разделение Германии на четыре зоны", "Создание Организации Объединённых Наций", "Предоставление независимости странам Африки"], "en": ["Rebuilding the economies of Western Europe", "Dividing Germany into four zones", "Founding the United Nations", "Granting independence to African countries"]})
T(W, "wh_contemporary", "advanced",
  ("Неліктен 1960 жыл «Африка жылы» деп аталады?", "1960 жылы Африканың 17 елі тәуелсіздік алды, олардың көпшілігі Францияның бұрынғы отарлары еді."),
  ("Почему 1960 год называют «Годом Африки»?", "В 1960 году независимость получили 17 африканских стран, большинство из них — бывшие колонии Франции."),
  ("Why is 1960 called the “Year of Africa”?", "Seventeen African countries became independent in 1960, most of them former French colonies."),
  {"kk": ["17 Африка елі тәуелсіздік алды", "Африка одағы құрылды", "ОАР-да апартеид жойылды", "Суэц каналы ашылды"], "ru": ["17 стран Африки получили независимость", "Был создан Африканский союз", "В ЮАР отменили апартеид", "Открылся Суэцкий канал"], "en": ["17 African countries became independent", "The African Union was founded", "Apartheid was abolished in South Africa", "The Suez Canal was opened"]})

G = "geography"
T(G, "geo_physical", "easy",
  ("Озон қабаты атмосфераның қай қабатында орналасқан?", "Озонның негізгі бөлігі стратосферада, шамамен 20–25 км биіктікте шоғырланған. Ол ультракүлгін сәулені сіңіреді."),
  ("В каком слое атмосферы находится озоновый слой?", "Основная часть озона сосредоточена в стратосфере, на высоте примерно 20–25 км. Он поглощает ультрафиолетовое излучение."),
  ("In which layer of the atmosphere is the ozone layer?", "Most ozone lies in the stratosphere at about 20–25 km. It absorbs ultraviolet radiation."),
  {"kk": ["Стратосфера", "Тропосфера", "Мезосфера", "Термосфера"], "ru": ["Стратосфера", "Тропосфера", "Мезосфера", "Термосфера"], "en": ["Stratosphere", "Troposphere", "Mesosphere", "Thermosphere"]})
T(G, "geo_physical", "medium",
  ("22 маусымда түсте Күн қай ендікте зенитте (дәл төбеде) болады?", "Жазғы күн тоқырауы күні Күн Солтүстік тропикте, шамамен 23,5° с. е. зенитте тұрады. Экваторда бұл күн мен түн теңелгенде болады."),
  ("На какой широте Солнце в полдень 22 июня стоит в зените?", "В день летнего солнцестояния Солнце в зените над Северным тропиком, около 23,5° с. ш. Над экватором это бывает в дни равноденствий."),
  ("At which latitude is the noon Sun directly overhead on 22 June?", "At the June solstice the Sun is overhead at the Tropic of Cancer, about 23.5° N. It is overhead at the equator at the equinoxes."),
  {"kk": ["23,5° с. е.", "0°", "66,5° с. е.", "23,5° о. е."], "ru": ["23,5° с. ш.", "0°", "66,5° с. ш.", "23,5° ю. ш."], "en": ["23.5° N", "0°", "66.5° N", "23.5° S"]})
T(G, "geo_kazakhstan", "medium",
  ("Қазақстандағы құрлықтың ең төменгі нүктесі қай ойыста?", "Маңғыстаудағы Қарақия ойысының түбі теңіз деңгейінен 132 м төмен жатыр."),
  ("В какой впадине находится самая низкая точка суши Казахстана?", "Дно впадины Карагие на Мангистау лежит на 132 м ниже уровня моря."),
  ("In which depression is the lowest dry-land point of Kazakhstan?", "The floor of the Karagiye depression in Mangystau lies 132 m below sea level."),
  {"kk": ["Қарақия", "Қауынды", "Каспий маңы ойпаты", "Алакөл"], "ru": ["Карагие", "Каунды", "Прикаспийская низменность", "Алаколь"], "en": ["Karagiye", "Kaundy", "Caspian Lowland", "Alakol"]})
T(G, "geo_physical", "easy",
  ("Еуразия мен Солтүстік Американы қай бұғаз бөліп тұр?", "Беринг бұғазы Чукотка мен Аляска арасында жатыр, Тынық және Солтүстік Мұзды мұхиттарды қосады."),
  ("Какой пролив разделяет Евразию и Северную Америку?", "Берингов пролив лежит между Чукоткой и Аляской и соединяет Тихий и Северный Ледовитый океаны."),
  ("Which strait separates Eurasia from North America?", "The Bering Strait lies between Chukotka and Alaska and links the Pacific and Arctic oceans."),
  {"kk": ["Беринг бұғазы", "Гибралтар бұғазы", "Дрейк бұғазы", "Малакка бұғазы"], "ru": ["Берингов пролив", "Гибралтарский пролив", "Пролив Дрейка", "Малаккский пролив"], "en": ["Bering Strait", "Strait of Gibraltar", "Drake Passage", "Strait of Malacca"]})
T(G, "geo_kazakhstan", "easy",
  ("Екібастұз қаласы қандай пайдалы қазбаны өндірумен танымал?", "Екібастұз бассейнінде тас көмір ашық әдіспен өндіріледі, ол жергілікті ірі ГРЭС-тердің отыны болып табылады."),
  ("Добычей какого полезного ископаемого известен город Экибастуз?", "В Экибастузском бассейне открытым способом добывают каменный уголь, он служит топливом для крупных местных ГРЭС."),
  ("Which mineral resource is the city of Ekibastuz known for?", "Hard coal is mined in open pits in the Ekibastuz basin and fuels the large local power stations."),
  {"kk": ["Тас көмір", "Мұнай", "Мыс кені", "Хромит"], "ru": ["Каменный уголь", "Нефть", "Медная руда", "Хромит"], "en": ["Hard coal", "Oil", "Copper ore", "Chromite"]})
T(G, "geo_world", "medium",
  ("Елде туу коэффициенті 22‰, өлім коэффициенті 8‰. Халықтың табиғи өсімін табыңыз.", "Табиғи өсім = туу − өлім = 22 − 8 = 14‰, яғни 1000 адамға 14 адам."),
  ("В стране рождаемость 22‰, смертность 8‰. Найдите естественный прирост населения.", "Естественный прирост = рождаемость − смертность = 22 − 8 = 14‰, то есть 14 человек на 1000 жителей."),
  ("A country has a birth rate of 22‰ and a death rate of 8‰. Find the natural increase.", "Natural increase = births − deaths = 22 − 8 = 14‰, or 14 people per 1000."),
  U([14, 30, 15, 2.75], "‰"), value=22 - 8)
T(G, "geo_physical", "medium",
  ("Гималай таулары қалай пайда болды?", "Үнді литосфералық тақтасы Еуразия тақтасымен соқтығысып, жер қыртысы қатпарланып көтерілді. Бұл үдеріс қазір де жалғасуда."),
  ("Как образовались Гималаи?", "Индийская литосферная плита столкнулась с Евразийской, земная кора смялась в складки и поднялась. Процесс продолжается и сейчас."),
  ("How were the Himalayas formed?", "The Indian plate collided with the Eurasian plate, folding and lifting the crust. The process is still going on."),
  {"kk": ["Үнді және Еуразия тақталарының соқтығысуынан", "Мұхит ортасындағы тақталардың ажырауынан", "Мұздықтардың шөгінділерінен", "Жеке жанартаулардың атқылауынан"], "ru": ["При столкновении Индийской и Евразийской плит", "При расхождении плит посреди океана", "Из отложений ледников", "Из-за извержений отдельных вулканов"], "en": ["By the collision of the Indian and Eurasian plates", "By plates moving apart in mid-ocean", "From glacial deposits", "By eruptions of single volcanoes"]})
T(G, "geo_physical", "advanced",
  ("Төмендегілердің қайсысы суық мұхит ағысы?", "Перу (Гумбольдт) ағысы Оңтүстік Американың батыс жағалауымен суық су әкеледі, бұл Атакама шөлінің құрғақтығына әсер етеді. Қалғандары – жылы ағыстар."),
  ("Какое из перечисленных океанических течений холодное?", "Перуанское течение (Гумбольдта) несёт холодную воду вдоль западного берега Южной Америки, что усиливает сухость пустыни Атакама. Остальные течения тёплые."),
  ("Which of these ocean currents is cold?", "The Peru (Humboldt) Current carries cold water along western South America, adding to the dryness of the Atacama. The others are warm."),
  {"kk": ["Перу", "Гольфстрим", "Куросио", "Бразилия"], "ru": ["Перуанское", "Гольфстрим", "Куросио", "Бразильское"], "en": ["Peru", "Gulf Stream", "Kuroshio", "Brazil"]})

Z = "law"
T(Z, "law_constitution", "medium",
  ("2026 жылғы Конституция бойынша Қазақстан Республикасының Құрылтайы неше депутаттан тұрады?", "Конституцияның 53-бабы: Құрылтай 145 депутаттан тұрады, олардың өкілеттік мерзімі – бес жыл."),
  ("Из скольких депутатов состоит Курултай Республики Казахстан по Конституции 2026 года?", "Статья 53 Конституции: Курултай состоит из 145 депутатов, срок их полномочий — пять лет."),
  ("How many deputies does the Kurultai of Kazakhstan have under the 2026 Constitution?", "Article 53: the Kurultai has 145 deputies, who serve five-year terms."),
  U([145, 98, 107, 50]), source=CONST + ", art. 53")
T(Z, "law_constitution", "advanced",
  ("2026 жылғы Конституция бойынша Конституциялық Соттың құрамы қандай?", "72-бап: Конституциялық Сот Төраға мен он судьядан тұрады, өкілеттік мерзімі – сегіз жыл."),
  ("Каков состав Конституционного Суда по Конституции 2026 года?", "Статья 72: Конституционный Суд состоит из Председателя и десяти судей, срок их полномочий — восемь лет."),
  ("What is the composition of the Constitutional Court under the 2026 Constitution?", "Article 72: the Court consists of a Chair and ten judges, who serve eight-year terms."),
  {"kk": ["Төраға және он судья", "Төраға және алты судья", "Төраға және он төрт судья", "Тек жеті судья"], "ru": ["Председатель и десять судей", "Председатель и шесть судей", "Председатель и четырнадцать судей", "Только семь судей"], "en": ["A Chair and ten judges", "A Chair and six judges", "A Chair and fourteen judges", "Seven judges only"]}, source=CONST + ", art. 72")
T(Z, "law_constitution", "medium",
  ("Қазақстан Республикасының Вице-Президенті қызметке қалай тағайындалады?", "49-бап: Вице-Президентті Президент Құрылтайдың келісімімен тағайындайды. Ол халықтық сайлауда сайланбайды."),
  ("Как назначается на должность Вице-Президент Республики Казахстан?", "Статья 49: Вице-Президента назначает Президент с согласия Курултая. На всенародных выборах его не избирают."),
  ("How is the Vice-President of Kazakhstan appointed?", "Article 49: the President appoints the Vice-President with the consent of the Kurultai. The post is not filled by popular vote."),
  {"kk": ["Құрылтайдың келісімімен Президент тағайындайды", "Халық тікелей сайлайды", "Премьер-Министр тағайындайды", "Конституциялық Сот сайлайды"], "ru": ["Президентом с согласия Курултая", "Прямым голосованием граждан", "Премьер-Министром", "Избирается Конституционным Судом"], "en": ["By the President with the consent of the Kurultai", "By direct popular vote", "By the Prime Minister", "By election in the Constitutional Court"]}, source=CONST + ", art. 49")
T(Z, "law_constitution", "advanced",
  ("Конституция бойынша Президенттікке кандидат кемінде неше жаста болуы және Қазақстанда соңғы неше жыл тұруы керек?", "43-бап: кемінде қырық жас және Қазақстанда соңғы он бес жыл тұру. Сондай-ақ туғаннан азаматтық, мемлекеттік тілді еркін меңгеру, жоғары білім талап етіледі."),
  ("Каковы по Конституции минимальный возраст кандидата в Президенты и срок его проживания в Казахстане?", "Статья 43: не моложе сорока лет и проживание в Казахстане последние пятнадцать лет. Также нужны гражданство по рождению, свободное владение государственным языком и высшее образование."),
  ("Under the Constitution, how old must a presidential candidate be, and how long must they have lived in Kazakhstan?", "Article 43: at least forty years old and resident for the last fifteen years. Citizenship by birth, fluent Kazakh and higher education are also required."),
  {"kk": ["40 жас, 15 жыл", "35 жас, 10 жыл", "40 жас, 10 жыл", "45 жас, 15 жыл"], "ru": ["40 лет, 15 лет", "35 лет, 10 лет", "40 лет, 10 лет", "45 лет, 15 лет"], "en": ["Aged 40, resident 15 years", "Aged 35, resident 10 years", "Aged 40, resident 10 years", "Aged 45, resident 15 years"]}, source=CONST + ", art. 43")
T(Z, "law_constitution", "medium",
  ("Қазақстан Халық Кеңесінің конституциялық мәртебесі қандай?", "70-бап: Қазақстан Халық Кеңесі – Қазақстан халқының мүддесін білдіретін жоғары консультативтік орган."),
  ("Каков конституционный статус Халық Кеңесі (Народного совета) Казахстана?", "Статья 70: Қазақстан Халық Кеңесі — высший консультативный орган, представляющий интересы народа Казахстана."),
  ("What is the constitutional status of Kazakhstan's Halyk Kenesi (People's Council)?", "Article 70: it is the highest consultative body, representing the interests of the people of Kazakhstan."),
  {"kk": ["Жоғары консультативтік орган", "Заң шығарушы органның жоғарғы палатасы", "Жоғары сот органы", "Орталық атқарушы орган"], "ru": ["Высший консультативный орган", "Верхняя палата законодательного органа", "Высший судебный орган", "Центральный исполнительный орган"], "en": ["The highest consultative body", "The upper house of the legislature", "The highest court", "A central executive body"]}, source=CONST + ", art. 70")
T(Z, "law_constitution", "easy",
  ("Конституция бойынша Қазақстанның мемлекеттік құрылымы мен басқару нысаны қандай?", "2-бап: Қазақстан Республикасы – унитарлы мемлекет, басқару нысаны – президенттік республика."),
  ("Каковы по Конституции государственное устройство и форма правления Казахстана?", "Статья 2: Республика Казахстан — унитарное государство, форма правления — президентская республика."),
  ("What are Kazakhstan's state structure and form of government under the Constitution?", "Article 2: Kazakhstan is a unitary state with a presidential form of government."),
  {"kk": ["Унитарлы мемлекет, президенттік республика", "Федерация, президенттік республика", "Унитарлы мемлекет, парламенттік республика", "Конфедерация, парламенттік монархия"], "ru": ["Унитарное государство, президентская республика", "Федерация, президентская республика", "Унитарное государство, парламентская республика", "Конфедерация, парламентская монархия"], "en": ["A unitary state and presidential republic", "A federation and presidential republic", "A unitary state and parliamentary republic", "A confederation and parliamentary monarchy"]}, source=CONST + ", art. 2")
T(Z, "law_labor_criminal", "medium",
  ("Кінәсіздік презумпциясы нені білдіреді?", "Адамның кінәсі заңды күшіне енген сот үкімімен анықталғанша, ол кінәсіз деп саналады. Ол өз кінәсіздігін дәлелдеуге міндетті емес."),
  ("Что означает презумпция невиновности?", "Лицо считается невиновным, пока его вина не установлена вступившим в силу приговором суда. Доказывать свою невиновность оно не обязано."),
  ("What does the presumption of innocence mean?", "A person is considered innocent until a court verdict that has taken effect establishes guilt. They do not have to prove their innocence."),
  {"kk": ["Сот үкімі күшіне енгенше адам кінәсіз саналады", "Айыпталушы өз кінәсіздігін өзі дәлелдеуі тиіс", "Алғаш рет қылмыс жасаған адам жазаланбайды", "Заңды білмеу жауапкершіліктен босатады"], "ru": ["Лицо считается невиновным до вступления в силу приговора суда", "Обвиняемый сам должен доказать свою невиновность", "Впервые совершивший преступление не наказывается", "Незнание закона освобождает от ответственности"], "en": ["A person is innocent until a court verdict takes effect", "The accused must prove their own innocence", "A first-time offender is not punished", "Not knowing the law removes liability"]})
T(Z, "law_civil_family", "medium",
  ("Төмендегілердің қайсысы коммерциялық заңды тұлға?", "ЖШС-тің негізгі мақсаты – пайда табу, сондықтан ол коммерциялық ұйым. Қоғамдық қор, діни бірлестік және тұтыну кооперативі – коммерциялық емес ұйымдар."),
  ("Какая из организаций является коммерческим юридическим лицом?", "Основная цель ТОО — извлечение прибыли, поэтому это коммерческая организация. Общественный фонд, религиозное объединение и потребительский кооператив — некоммерческие."),
  ("Which of these is a commercial legal entity?", "A limited liability partnership exists to make a profit, so it is commercial. A public foundation, a religious association and a consumer cooperative are non-commercial."),
  {"kk": ["Жауапкершілігі шектеулі серіктестік", "Қоғамдық қор", "Діни бірлестік", "Тұтыну кооперативі"], "ru": ["Товарищество с ограниченной ответственностью", "Общественный фонд", "Религиозное объединение", "Потребительский кооператив"], "en": ["Limited liability partnership", "Public foundation", "Religious association", "Consumer cooperative"]})

R = "reading_literacy"
T(R, "rl_inference", "medium",
  ("Мәтін: «Аралар бал шырынын тапқан соң ұяға оралып, “би” билейді. Бидің бағыты гүл алаңының Күнге қатысты орнын, ал ұзақтығы оған дейінгі қашықтықты көрсетеді». Мәтіннен қандай қорытынды шығады?", "Бидің бағыты мен ұзақтығы азық орнын хабарлайды, яғни аралар қозғалыс арқылы ақпарат алмасады."),
  ("Текст: «Найдя нектар, пчёлы возвращаются в улей и исполняют “танец”. Его направление показывает положение цветов относительно Солнца, а длительность — расстояние до них». Какой вывод следует из текста?", "Направление и длительность танца сообщают, где находится пища, значит пчёлы обмениваются информацией движением."),
  ("Text: “After finding nectar, bees return to the hive and perform a ‘dance’. Its direction shows where the flowers are relative to the Sun, and its length shows how far away they are.” What follows from the text?", "The direction and length of the dance tell others where the food is, so bees share information through movement."),
  {"kk": ["Аралар қозғалыс арқылы ақпарат береді", "Аралар түнде ғана ұшады", "Би аралардың шаршағанын білдіреді", "Аралар гүлді тек иісінен табады"], "ru": ["Пчёлы передают информацию движением", "Пчёлы летают только ночью", "Танец означает, что пчёлы устали", "Пчёлы находят цветы только по запаху"], "en": ["Bees pass on information through movement", "Bees fly only at night", "The dance shows that bees are tired", "Bees find flowers only by smell"]})
T(R, "rl_details", "medium",
  ("Хабарландыру: «Жүзу секциясына 8–12 жастағы балалар қабылданады. Сабақ дүйсенбі және бейсенбі, 16:00-де. Дәрігер анықтамасы міндетті. Алғашқы сабақ тегін». Қай бала шарттарға толық сай келеді?", "Жасы 8–12 аралығында, анықтамасы бар және дүйсенбі-бейсенбі бос бала сай келеді. Қалғандарында бір шарт орындалмайды."),
  ("Объявление: «В секцию плавания принимают детей 8–12 лет. Занятия по понедельникам и четвергам в 16:00. Справка от врача обязательна. Первое занятие бесплатно». Какой ребёнок полностью соответствует условиям?", "Подходит ребёнок 8–12 лет со справкой, свободный в понедельник и четверг. У остальных нарушено одно из условий."),
  ("Notice: “The swimming club takes children aged 8–12. Classes are on Mondays and Thursdays at 16:00. A doctor's note is required. The first class is free.” Which child meets all the conditions?", "The child must be 8–12, have a note and be free on Monday and Thursday. Each of the others fails one condition."),
  {"kk": ["10 жаста, анықтамасы бар, дүйсенбі мен бейсенбі бос", "7 жаста, анықтамасы бар, күн сайын бос", "11 жаста, анықтамасы жоқ, дүйсенбі мен бейсенбі бос", "12 жаста, анықтамасы бар, тек сейсенбі бос"], "ru": ["10 лет, есть справка, свободен в понедельник и четверг", "7 лет, есть справка, свободен каждый день", "11 лет, нет справки, свободен в понедельник и четверг", "12 лет, есть справка, свободен только во вторник"], "en": ["Aged 10, has a note, free on Monday and Thursday", "Aged 7, has a note, free every day", "Aged 11, no note, free on Monday and Thursday", "Aged 12, has a note, free only on Tuesday"]})
T(R, "rl_main_idea", "medium",
  ("Мәтін: «Қала орталығында ағаш көлеңкесіндегі көше жазда ашық көшеден бірнеше градусқа салқын болады. Ағаштар шаңды ұстап, шуды азайтады. Сондықтан жаңа аудан жобасында ағаш отырғызу жол салумен қатар жоспарлануы тиіс». Автордың негізгі ойы қандай?", "Автор ағаштың пайдасын дәлел етіп, көгалдандыруды жобаның міндетті бөлігі ету керек деген қорытынды жасайды."),
  ("Текст: «Летом улица в тени деревьев на несколько градусов прохладнее открытой. Деревья задерживают пыль и снижают шум. Поэтому в проекте нового района озеленение нужно планировать одновременно с дорогами». Какова главная мысль автора?", "Польза деревьев служит доводом, а вывод автора — озеленение должно быть обязательной частью проекта."),
  ("Text: “In summer a tree-shaded street is several degrees cooler than an open one. Trees trap dust and reduce noise. So in a new district planting should be planned together with the roads.” What is the author's main idea?", "The benefits of trees are the argument; the conclusion is that planting must be part of the plan from the start."),
  {"kk": ["Көгалдандыру аудан жобасының міндетті бөлігі болуы керек", "Жаңа жолдар салуды тоқтату керек", "Қала орталығында өмір сүру қауіпті", "Ағаштар тек сәндік үшін керек"], "ru": ["Озеленение должно быть обязательной частью проекта района", "Строительство новых дорог нужно прекратить", "Жить в центре города опасно", "Деревья нужны только для красоты"], "en": ["Planting must be a required part of a district plan", "Building new roads should stop", "Living in the city centre is dangerous", "Trees are only decorative"]})
T(R, "rl_details", "advanced",
  ("Мәтін: «Дәрі қаптамасында: ересектерге күніне 3 рет 1 таблеткадан, тамақтан кейін. 12 жасқа дейінгі балаларға – жартысынан. Емдеу 5 күннен аспауы тиіс». Ересек адамға толық емдеу курсына ең көбі неше таблетка керек?", "Күніне 3 · 1 = 3 таблетка, ең көбі 5 күн: 3 · 5 = 15."),
  ("Текст: «На упаковке лекарства: взрослым по 1 таблетке 3 раза в день после еды. Детям до 12 лет — по половине. Курс не более 5 дней». Сколько таблеток самое большее нужно взрослому на полный курс?", "В день 3 · 1 = 3 таблетки, не более 5 дней: 3 · 5 = 15."),
  ("Text: “On the package: adults, 1 tablet 3 times a day after meals. Children under 12, half a tablet. Do not use for more than 5 days.” What is the most tablets an adult needs for a full course?", "That is 3 · 1 = 3 tablets a day for at most 5 days: 3 · 5 = 15."),
  U([15, 8, 5, 7.5]), value=3 * 1 * 5)
T(R, "rl_inference", "advanced",
  ("Мәтін: «Дәмхана иесі: “Мәзірге салат қосқаннан кейін бір айда келушілер көбейді, демек адамдар салат үшін келеді”, – деді. Дәл сол айда дәмхананың жанынан жаңа университет ғимараты ашылған еді». Иесінің пайымындағы қате неде?", "Екі оқиғаның қатар болуы біреуі екіншісінің себебі дегенді білдірмейді. Келушілерді жаңа университет те көбейтуі мүмкін."),
  ("Текст: «Хозяин кафе сказал: “Через месяц после того, как в меню появились салаты, посетителей стало больше, значит, люди приходят за салатами”. В том же месяце рядом открылся новый корпус университета». В чём ошибка его рассуждения?", "Совпадение событий по времени не доказывает причинную связь. Рост мог вызвать новый корпус университета."),
  ("Text: “A café owner said, ‘A month after we added salads to the menu we had more customers, so people come for the salads.’ That same month a new university building opened next door.” What is wrong with this reasoning?", "Two things happening together does not prove that one caused the other. The new university building could explain the rise."),
  {"kk": ["Уақыт жағынан сәйкестікті себеп деп қабылдаған", "Келушілер санын дұрыс санамаған", "Салаттың бағасын көрсетпеген", "Университет туралы өтірік айтқан"], "ru": ["Совпадение по времени принято за причину", "Число посетителей подсчитано неверно", "Не указана цена салата", "Он солгал об университете"], "en": ["He took a coincidence in time for a cause", "He counted the customers wrongly", "He did not give the price of the salads", "He lied about the university"]})
T(R, "rl_inference", "medium",
  ("Мәтін: «Ержан терезеге қарап, қолшатырын алды да, резеңке етігін киді. Аулада балалар шалшықтан секіріп ойнап жүр екен». Далада ауа райы қандай екенін қай деректер көрсетеді?", "Жаңбыр туралы тікелей айтылмаған, бірақ қолшатыр, резеңке етік және шалшық соны білдіреді."),
  ("Текст: «Ержан посмотрел в окно, взял зонт и надел резиновые сапоги. Во дворе дети прыгали через лужи». Какие детали указывают на погоду?", "О дожде прямо не сказано, но на него указывают зонт, резиновые сапоги и лужи."),
  ("Text: “Yerzhan looked out of the window, took an umbrella and put on rubber boots. In the yard children were jumping over puddles.” Which details point to the weather?", "Rain is never mentioned, but the umbrella, the rubber boots and the puddles all point to it."),
  {"kk": ["Қолшатыр, резеңке етік, шалшық", "Терезе, аула, балалар", "Ержанның есімі мен жасы", "Балалардың күлкісі мен әні"], "ru": ["Зонт, резиновые сапоги, лужи", "Окно, двор, дети", "Имя и возраст Ержана", "Смех и песни детей"], "en": ["The umbrella, rubber boots and puddles", "The window, the yard and the children", "Yerzhan's name and age", "The children's laughter and songs"]})
