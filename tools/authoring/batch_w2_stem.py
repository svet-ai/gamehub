"""December 2026, batch 2: mathematics, mathematical literacy, physics, chemistry, biology, informatics."""
from datetime import date, timedelta
from fractions import Fraction
from math import log, sqrt

from lib import T, U


def W(kk, ru, en):
    return {"kk": kk, "ru": ru, "en": en}


M = "mathematics"
T(M, "math_functions", "medium",
  ("cos α = −3/5 және α – II ширек бұрышы. tg α мәнін табыңыз.", "II ширекте синус оң: sin α = √(1 − 9/25) = 4/5. tg α = sin α / cos α = −4/3."),
  ("cos α = −3/5, α — угол II четверти. Найдите tg α.", "Во II четверти синус положителен: sin α = √(1 − 9/25) = 4/5. tg α = sin α / cos α = −4/3."),
  ("cos α = −3/5 and α lies in the second quadrant. Find tan α.", "Sine is positive in the second quadrant: sin α = √(1 − 9/25) = 4/5, so tan α = −4/3."),
  ["−4/3", "4/3", "−3/4", "3/4"], value="−" + str(Fraction(4, 5) / Fraction(3, 5)))
T(M, "math_algebra", "medium",
  ("Алғашқы 20 тақ натурал санның қосындысын табыңыз.", "1 + 3 + … + 39 – арифметикалық прогрессия: (1 + 39)/2 · 20 = 400. Жалпы, алғашқы n тақ санның қосындысы n²."),
  ("Найдите сумму первых 20 нечётных натуральных чисел.", "1 + 3 + … + 39 — арифметическая прогрессия: (1 + 39)/2 · 20 = 400. Вообще сумма первых n нечётных чисел равна n²."),
  ("Find the sum of the first 20 odd natural numbers.", "1 + 3 + … + 39 is an arithmetic progression: (1 + 39)/2 · 20 = 400. In general the first n odd numbers sum to n²."),
  U([400, 420, 380, 210]), value=sum(range(1, 40, 2)))
T(M, "math_geometry", "advanced",
  ("Кубтың диагоналі 6√3 см. Оның көлемін табыңыз.", "Қыры a болса, диагоналі a√3, сондықтан a = 6 см. V = 6³ = 216 см³."),
  ("Диагональ куба равна 6√3 см. Найдите его объём.", "Диагональ куба с ребром a равна a√3, значит a = 6 см. V = 6³ = 216 см³."),
  ("The space diagonal of a cube is 6√3 cm. Find its volume.", "A cube with edge a has diagonal a√3, so a = 6 cm and V = 6³ = 216 cm³."),
  U([216, 108, 72, 36], "см³", "см³", "cm³"), value=round((6 * sqrt(3) / sqrt(3)) ** 3, 9))
T(M, "math_functions", "advanced",
  ("y = 1/x қисығымен, Ox осімен, x = 1 және x = e түзулерімен шектелген фигураның ауданын табыңыз.", "S = ∫₁ᵉ dx/x = ln e − ln 1 = 1."),
  ("Найдите площадь фигуры, ограниченной кривой y = 1/x, осью Ox и прямыми x = 1 и x = e.", "S = ∫₁ᵉ dx/x = ln e − ln 1 = 1."),
  ("Find the area bounded by y = 1/x, the x-axis and the lines x = 1 and x = e.", "S = ∫₁ᵉ dx/x = ln e − ln 1 = 1."),
  ["1", "e", "e − 1", "1/e"])
T(M, "math_geometry", "easy",
  ("Шеңбер доғасына тірелген центрлік бұрыш 130°. Сол доғаға тірелген іштей сызылған бұрышты табыңыз.", "Іштей сызылған бұрыш сол доғаға тірелген центрлік бұрыштың жартысына тең: 130° : 2 = 65°."),
  ("Центральный угол, опирающийся на дугу, равен 130°. Найдите вписанный угол, опирающийся на ту же дугу.", "Вписанный угол равен половине центрального угла, опирающегося на ту же дугу: 130° : 2 = 65°."),
  ("A central angle standing on an arc is 130°. Find the inscribed angle on the same arc.", "An inscribed angle is half the central angle on the same arc: 130° ÷ 2 = 65°."),
  U([65, 130, 50, 115], "°"), value=130 / 2)
T(M, "math_algebra", "advanced",
  ("Негіздері әртүрлі екі логарифмнің көбейтіндісін ықшамдаңыз: log₂3 · log₃8.", "Негізді ауыстыру формуласы: log₂3 · log₃8 = log₂8 = 3."),
  ("Упростите произведение двух логарифмов с разными основаниями: log₂3 · log₃8.", "По формуле перехода к другому основанию log₂3 · log₃8 = log₂8 = 3."),
  ("Simplify the product of two logarithms with different bases: log₂3 · log₃8.", "By the change-of-base rule, log₂3 · log₃8 = log₂8 = 3."),
  U([3, 8, 24, 2]), value=round(log(3, 2) * log(8, 3), 9))
T(M, "math_algebra", "easy",
  ("2x + y = 8 және x − y = 1 теңдеулер жүйесінің шешімі (x; y) болса, x · y неге тең?", "Теңдеулерді қоссақ, 3x = 9, x = 3, y = 2. Көбейтінді 3 · 2 = 6."),
  ("Пара (x; y) — решение системы 2x + y = 8, x − y = 1. Чему равно x · y?", "Сложим уравнения: 3x = 9, x = 3, y = 2. Произведение 3 · 2 = 6."),
  ("(x; y) solves the system 2x + y = 8, x − y = 1. What is x · y?", "Adding the equations gives 3x = 9, so x = 3 and y = 2. The product is 3 · 2 = 6."),
  U([6, 5, 12, 7]), value=[x * y for x in range(-20, 20) for y in range(-20, 20) if 2 * x + y == 8 and x - y == 1][0])
T(M, "math_geometry", "medium",
  ("Параллелограмның қабырғалары 6 см және 8 см, араларындағы бұрыш 30°. Ауданын табыңыз.", "S = ab·sin α = 6 · 8 · 0,5 = 24 см²."),
  ("Стороны параллелограмма 6 см и 8 см, угол между ними 30°. Найдите площадь.", "S = ab·sin α = 6 · 8 · 0,5 = 24 см²."),
  ("A parallelogram has sides 6 cm and 8 cm with a 30° angle between them. Find its area.", "S = ab·sin α = 6 · 8 · 0.5 = 24 cm²."),
  U([24, 48, 12, 28], "см²", "см²", "cm²"), value=6 * 8 * 0.5)
_z = (2 + 1j) * (3 - 2j)
T(M, "math_algebra", "advanced",
  ("(2 + i)(3 − 2i) комплекс сандарының көбейтіндісін табыңыз.", "6 − 4i + 3i − 2i² = 6 − i + 2 = 8 − i, себебі i² = −1."),
  ("Найдите произведение комплексных чисел (2 + i)(3 − 2i).", "6 − 4i + 3i − 2i² = 6 − i + 2 = 8 − i, так как i² = −1."),
  ("Find the product of the complex numbers (2 + i)(3 − 2i).", "6 − 4i + 3i − 2i² = 6 − i + 2 = 8 − i, because i² = −1."),
  ["8 − i", "4 − i", "8 + i", "6 − 2i"], value="{:.0f} {} i".format(_z.real, {-1.0: "−", 1.0: "+"}[_z.imag]))
T(M, "math_functions", "medium",
  ("f(x) = ln(2x − 1) функциясы берілген. f′(1) мәнін табыңыз.", "Күрделі функция туындысы: f′(x) = 2/(2x − 1). f′(1) = 2/1 = 2."),
  ("Дана функция f(x) = ln(2x − 1). Найдите f′(1).", "Производная сложной функции: f′(x) = 2/(2x − 1). f′(1) = 2/1 = 2."),
  ("Given f(x) = ln(2x − 1), find f′(1).", "By the chain rule f′(x) = 2/(2x − 1), so f′(1) = 2/1 = 2."),
  U([2, 1, 0, 0.5]), value=2 / (2 * 1 - 1))

L = "math_literacy"
T(L, "ml_practical", "easy",
  ("Дәурен 4,5 км жолды 54 минутта жаяу жүріп өтті. Оның орташа жылдамдығы неше км/сағ?", "54 мин = 0,9 сағ. 4,5 : 0,9 = 5 км/сағ."),
  ("Даурен прошёл 4,5 км за 54 минуты. Какова его средняя скорость в км/ч?", "54 мин = 0,9 ч. 4,5 : 0,9 = 5 км/ч."),
  ("Dauren walked 4.5 km in 54 minutes. What was the average speed in km/h?", "54 min = 0.9 h, and 4.5 ÷ 0.9 = 5 km/h."),
  U([5, 4.5, 6, 8.3], "км/сағ", "км/ч", "km/h"), value=round(4.5 / (54 / 60), 9))
T(L, "ml_practical", "medium",
  ("Ұзындығы 12 м, биіктігі 3 м қабырғада ауданы 4 м² есік бар. Қабырға екі қабат боялады, 1 л бояу 8 м²-ге жетеді. Неше литр бояу керек?", "Боялатын аудан 12·3 − 4 = 32 м², екі қабат – 64 м². 64 : 8 = 8 л."),
  ("В стене длиной 12 м и высотой 3 м есть дверь площадью 4 м². Стену красят в два слоя, 1 л краски хватает на 8 м². Сколько литров нужно?", "Площадь окраски 12·3 − 4 = 32 м², два слоя — 64 м². 64 : 8 = 8 л."),
  ("A wall 12 m long and 3 m high contains a 4 m² door. It gets two coats, and 1 L of paint covers 8 m². How many litres are needed?", "The painted area is 12·3 − 4 = 32 m², or 64 m² for two coats. 64 ÷ 8 = 8 L."),
  U([8, 4, 9, 4.5], "л", "л", "L"), value=(12 * 3 - 4) * 2 / 8)
T(L, "ml_percent", "advanced",
  ("Тауардың 16% ҚҚС қосылған бағасы 58 000 теңге. Салықсыз бағасы қанша?", "ҚҚС қосылған баға салықсыз бағаның 116%-ы: 58 000 : 1,16 = 50 000 теңге. 58 000-ның 16%-ын шегеру – қате тәсіл."),
  ("Цена товара с НДС 16% равна 58 000 тенге. Какова цена без налога?", "Цена с НДС составляет 116% цены без налога: 58 000 : 1,16 = 50 000 тенге. Вычесть 16% от 58 000 — неверный способ."),
  ("A price including 16% VAT is 58,000 tenge. What is the price without the tax?", "The price with VAT is 116% of the net price: 58,000 ÷ 1.16 = 50,000 tenge. Subtracting 16% of 58,000 is a mistake."),
  U([50000, 48720, 42000, 49000], "теңге", "тенге", "tenge"), value=round(58000 / 1.16, 6))
T(L, "ml_data", "easy",
  ("Бес күндік ауа температурасы: 12, 15, 11, 20, 17 °C. Деректердің өзгеру ауқымын табыңыз.", "Ауқым – ең үлкен және ең кіші мәндердің айырмасы: 20 − 11 = 9."),
  ("Температура за пять дней: 12, 15, 11, 20, 17 °C. Найдите размах данных.", "Размах — разность наибольшего и наименьшего значений: 20 − 11 = 9."),
  ("Temperatures over five days were 12, 15, 11, 20 and 17 °C. Find the range of the data.", "The range is the largest value minus the smallest: 20 − 11 = 9."),
  U([9, 15, 5, 20], "°C"), value=max(12, 15, 11, 20, 17) - min(12, 15, 11, 20, 17))
T(L, "ml_practical", "medium",
  ("Заңдылықты тауып, келесі санды анықтаңыз: 3, 7, 15, 31, …", "Әр сан алдыңғысын екі еселеп, 1 қосқанға тең: 31 · 2 + 1 = 63."),
  ("Найдите закономерность и следующее число: 3, 7, 15, 31, …", "Каждое число равно удвоенному предыдущему плюс 1: 31 · 2 + 1 = 63."),
  ("Find the pattern and the next number: 3, 7, 15, 31, …", "Each number is twice the previous one plus 1: 31 · 2 + 1 = 63."),
  U([63, 47, 62, 55]), value=31 * 2 + 1)
T(L, "ml_practical", "medium",
  ("Аквариумның өлшемдері 40 см × 30 см × 20 см. Оған толтыра құйғанда неше литр су сыяды?", "40 · 30 · 20 = 24 000 см³. 1 л = 1000 см³, сондықтан 24 л."),
  ("Размеры аквариума 40 см × 30 см × 20 см. Сколько литров воды он вмещает?", "40 · 30 · 20 = 24 000 см³. 1 л = 1000 см³, значит 24 л."),
  ("An aquarium measures 40 cm × 30 cm × 20 cm. How many litres of water does it hold?", "40 · 30 · 20 = 24,000 cm³. Since 1 L = 1000 cm³, that is 24 L."),
  U([24, 2.4, 240, 90], "л", "л", "L"), value=40 * 30 * 20 / 1000)
T(L, "ml_data", "advanced",
  ("Екі ойын сүйегі лақтырылды. Ұпайлар қосындысы 10 болу ықтималдығын табыңыз.", "Барлығы 36 нәтиже. Қолайлылары: (4; 6), (5; 5), (6; 4) – 3. Ықтималдық 3/36 = 1/12."),
  ("Бросают две игральные кости. Какова вероятность, что сумма очков равна 10?", "Всего 36 исходов. Подходят (4; 6), (5; 5), (6; 4) — 3. Вероятность 3/36 = 1/12."),
  ("Two dice are rolled. What is the probability that the total is 10?", "There are 36 outcomes, and (4; 6), (5; 5), (6; 4) fit: 3/36 = 1/12."),
  ["1/12", "1/18", "1/6", "5/36"], value=str(Fraction(sum(a + b == 10 for a in range(1, 7) for b in range(1, 7)), 36)))
_d = [["Дүйсенбі", "Сейсенбі", "Сәрсенбі", "Бейсенбі", "Жұма", "Сенбі", "Жексенбі"], ["Понедельник", "Вторник", "Среда", "Четверг", "Пятница", "Суббота", "Воскресенье"], ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]]
T(L, "ml_practical", "medium",
  ("Бір жылы 1 наурыз дүйсенбіге сәйкес келді. Сол жылы 1 сәуір аптаның қай күні болады?", "Наурызда 31 күн бар: 31 = 4 · 7 + 3. Дүйсенбіден кейінгі үшінші күн – бейсенбі."),
  ("В некотором году 1 марта — понедельник. Каким днём недели будет 1 апреля того же года?", "В марте 31 день: 31 = 4 · 7 + 3. Третий день после понедельника — четверг."),
  ("In a certain year 1 March is a Monday. What day of the week is 1 April that year?", "March has 31 days, and 31 = 4 · 7 + 3. Three days after Monday is Thursday."),
  W(*[[d[3], d[2], d[4], d[0]] for d in _d]), value=_d[2][(date(2021, 3, 1) + timedelta(31)).weekday()])
T(L, "ml_practical", "advanced",
  ("Әкесі ұлынан 4 есе үлкен. 20 жылдан кейін ол ұлынан 2 есе үлкен болады. Ұлы қазір неше жаста?", "Ұлы x, әкесі 4x жаста. 4x + 20 = 2(x + 20), 2x = 20, x = 10."),
  ("Отец в 4 раза старше сына. Через 20 лет он будет старше сына в 2 раза. Сколько лет сыну сейчас?", "Сыну x лет, отцу 4x. 4x + 20 = 2(x + 20), 2x = 20, x = 10."),
  ("A father is 4 times as old as his son. In 20 years he will be twice as old. How old is the son now?", "Let the son be x and the father 4x. Then 4x + 20 = 2(x + 20), so 2x = 20 and x = 10."),
  U([10, 8, 12, 20]), value=[x for x in range(1, 60) if 4 * x + 20 == 2 * (x + 20)][0])
T(L, "ml_percent", "advanced",
  ("Банк мөлшерлемесі 20%-дан 25%-ға көтерілді. Қай тұжырым дұрыс?", "Айырма 25 − 20 = 5 пайыздық тармақ. Салыстырмалы өсім 5/20 = 25%."),
  ("Банковская ставка выросла с 20% до 25%. Какое утверждение верно?", "Разность 25 − 20 = 5 процентных пунктов. Относительный рост 5/20 = 25%."),
  ("A bank rate rose from 20% to 25%. Which statement is correct?", "The difference is 25 − 20 = 5 percentage points. The relative increase is 5/20 = 25%."),
  W(["5 пайыздық тармаққа, яғни 25%-ға өсті", "5%-ға өсті", "20 пайыздық тармаққа өсті", "5 пайыздық тармаққа, яғни 20%-ға өсті"], ["Выросла на 5 процентных пунктов, то есть на 25%", "Выросла на 5%", "Выросла на 20 процентных пунктов", "Выросла на 5 процентных пунктов, то есть на 20%"], ["It rose by 5 percentage points, that is by 25%", "It rose by 5%", "It rose by 20 percentage points", "It rose by 5 percentage points, that is by 20%"]))

P = "physics"
T(P, "phys_mechanics", "medium",
  ("Массасы 60 кг адам 10 с ішінде 5 м биіктікке көтерілді. Оның ауырлық күшіне қарсы дамытқан қуаты қандай? (g = 10 м/с²)", "P = mgh/t = 60 · 10 · 5 / 10 = 300 Вт."),
  ("Человек массой 60 кг поднялся на высоту 5 м за 10 с. Какую мощность он развил против силы тяжести? (g = 10 м/с²)", "P = mgh/t = 60 · 10 · 5 / 10 = 300 Вт."),
  ("A 60 kg person climbs 5 m in 10 s. What power is developed against gravity? (g = 10 m/s²)", "P = mgh/t = 60 · 10 · 5 / 10 = 300 W."),
  U([300, 3000, 30, 120], "Вт", "Вт", "W"), value=60 * 10 * 5 / 10)
T(P, "phys_mechanics", "medium",
  ("Қатаңдығы 200 Н/м серіппе 5 см-ге созылды. Оның потенциалдық энергиясы қандай?", "E = kx²/2 = 200 · 0,05² / 2 = 0,25 Дж. Сантиметрді метрге айналдыру керек."),
  ("Пружину жёсткостью 200 Н/м растянули на 5 см. Какова её потенциальная энергия?", "E = kx²/2 = 200 · 0,05² / 2 = 0,25 Дж. Сантиметры нужно перевести в метры."),
  ("A spring of stiffness 200 N/m is stretched by 5 cm. What is its potential energy?", "E = kx²/2 = 200 · 0.05² / 2 = 0.25 J. The centimetres must be converted to metres."),
  U([0.25, 0.5, 5, 2500], "Дж", "Дж", "J"), value=round(200 * 0.05 ** 2 / 2, 9))
T(P, "phys_mechanics", "easy",
  ("Айда еркін түсу үдеуі 1,6 м/с². Массасы 50 кг дененің Айдағы ауырлық күшін табыңыз.", "F = mg = 50 · 1,6 = 80 Н. Масса өзгермейді, ауырлық күші азаяды."),
  ("Ускорение свободного падения на Луне 1,6 м/с². Какая сила тяжести действует там на тело массой 50 кг?", "F = mg = 50 · 1,6 = 80 Н. Масса не меняется, а сила тяжести меньше."),
  ("Gravitational acceleration on the Moon is 1.6 m/s². What is the force of gravity on a 50 kg body there?", "F = mg = 50 · 1.6 = 80 N. The mass is unchanged but the weight is smaller."),
  U([80, 500, 31.25, 8], "Н", "Н", "N"), value=50 * 1.6)
T(P, "phys_electricity", "medium",
  ("ЭҚК-і 12 В, ішкі кедергісі 1 Ом ток көзіне 5 Ом резистор қосылған. Тізбектегі ток күшін табыңыз.", "Толық тізбек үшін Ом заңы: I = ε/(R + r) = 12/(5 + 1) = 2 А."),
  ("К источнику с ЭДС 12 В и внутренним сопротивлением 1 Ом подключён резистор 5 Ом. Найдите силу тока.", "Закон Ома для полной цепи: I = ε/(R + r) = 12/(5 + 1) = 2 А."),
  ("A 5 Ω resistor is connected to a source with EMF 12 V and internal resistance 1 Ω. Find the current.", "Ohm's law for the whole circuit: I = ε/(R + r) = 12/(5 + 1) = 2 A."),
  U([2, 2.4, 3, 12], "А", "А", "A"), value=12 / (5 + 1))
T(P, "phys_thermo_optics", "easy",
  ("0 °C-тағы 0,5 кг мұзды еріту үшін қанша жылу керек? (λ = 330 кДж/кг)", "Q = λm = 330 · 0,5 = 165 кДж. Балқу кезінде температура өзгермейді."),
  ("Сколько теплоты нужно, чтобы расплавить 0,5 кг льда при 0 °C? (λ = 330 кДж/кг)", "Q = λm = 330 · 0,5 = 165 кДж. При плавлении температура не меняется."),
  ("How much heat is needed to melt 0.5 kg of ice at 0 °C? (λ = 330 kJ/kg)", "Q = λm = 330 · 0.5 = 165 kJ. The temperature stays constant during melting."),
  U([165, 330, 660, 16.5], "кДж", "кДж", "kJ"), value=330 * 0.5)
T(P, "phys_mechanics", "easy",
  ("Ауада дыбыс 340 м/с жылдамдықпен тарайды. Жиілігі 170 Гц дыбыс толқынының ұзындығы қандай?", "λ = v/ν = 340/170 = 2 м."),
  ("Звук в воздухе распространяется со скоростью 340 м/с. Какова длина звуковой волны частотой 170 Гц?", "λ = v/ν = 340/170 = 2 м."),
  ("Sound travels through air at 340 m/s. What is the wavelength of a 170 Hz sound?", "λ = v/ν = 340/170 = 2 m."),
  U([2, 0.5, 170, 510], "м", "м", "m"), value=340 / 170)
T(P, "phys_thermo_optics", "advanced",
  ("Энергиясы 5 эВ фотон шығу жұмысы 3 эВ металға түседі. Фотоэлектронның ең үлкен кинетикалық энергиясы қандай?", "Эйнштейн теңдеуі: hν = A + Eₖ, Eₖ = 5 − 3 = 2 эВ."),
  ("Фотон с энергией 5 эВ падает на металл с работой выхода 3 эВ. Какова максимальная кинетическая энергия фотоэлектрона?", "Уравнение Эйнштейна: hν = A + Eₖ, Eₖ = 5 − 3 = 2 эВ."),
  ("A 5 eV photon strikes a metal with a work function of 3 eV. What is the maximum kinetic energy of the photoelectron?", "Einstein's equation: hν = A + Eₖ, so Eₖ = 5 − 3 = 2 eV."),
  U([2, 8, 15, 3], "эВ", "эВ", "eV"), value=5 - 3)
T(P, "phys_electricity", "advanced",
  ("Контурды тесіп өтетін магнит ағыны 0,02 с ішінде 0,06 Вб-ге бірқалыпты кеміді. Контурдағы индукция ЭҚК-ін табыңыз.", "Фарадей заңы: |ε| = ΔΦ/Δt = 0,06/0,02 = 3 В."),
  ("Магнитный поток через контур равномерно уменьшился на 0,06 Вб за 0,02 с. Найдите ЭДС индукции в контуре.", "Закон Фарадея: |ε| = ΔΦ/Δt = 0,06/0,02 = 3 В."),
  ("The magnetic flux through a loop falls steadily by 0.06 Wb in 0.02 s. Find the induced EMF.", "Faraday's law: |ε| = ΔΦ/Δt = 0.06/0.02 = 3 V."),
  U([3, 0.0012, 0.33, 30], "В", "В", "V"), value=round(0.06 / 0.02, 9))
T(P, "phys_thermo_optics", "medium",
  ("Жабық ыдыстағы газдың қысымы 300 К-де 200 кПа. Газды 450 К-ге дейін қыздырса, қысымы қандай болады?", "Көлем тұрақты: p₁/T₁ = p₂/T₂, p₂ = 200 · 450/300 = 300 кПа."),
  ("Давление газа в закрытом сосуде при 300 К равно 200 кПа. Каким оно станет при нагревании до 450 К?", "Объём постоянен: p₁/T₁ = p₂/T₂, p₂ = 200 · 450/300 = 300 кПа."),
  ("Gas in a sealed vessel has a pressure of 200 kPa at 300 K. What is the pressure at 450 K?", "At constant volume p₁/T₁ = p₂/T₂, so p₂ = 200 · 450/300 = 300 kPa."),
  U([300, 133, 350, 450], "кПа", "кПа", "kPa"), value=200 * 450 / 300)
T(P, "phys_thermo_optics", "advanced",
  ("Уран-238 ядросы (Z = 92) бір альфа-бөлшек шығарады. Түзілген ядроның массалық саны A мен зарядтық саны Z қандай?", "Альфа-бөлшек – A = 4, Z = 2. Сондықтан A = 238 − 4 = 234, Z = 92 − 2 = 90, бұл – торий-234."),
  ("Ядро урана-238 (Z = 92) испускает одну альфа-частицу. Каковы массовое число A и зарядовое число Z нового ядра?", "У альфа-частицы A = 4, Z = 2. Поэтому A = 238 − 4 = 234, Z = 92 − 2 = 90 — это торий-234."),
  ("A uranium-238 nucleus (Z = 92) emits one alpha particle. What are the mass number A and atomic number Z of the new nucleus?", "An alpha particle has A = 4 and Z = 2, so A = 238 − 4 = 234 and Z = 92 − 2 = 90: thorium-234."),
  ["A = 234, Z = 90", "A = 238, Z = 93", "A = 236, Z = 88", "A = 234, Z = 92"], value=f"A = {238 - 4}, Z = {92 - 2}")

C = "chemistry"
T(C, "chem_general", "easy",
  ("Хлор-37 изотопының ядросында неше нейтрон бар? (Z = 17)", "Нейтрон саны N = A − Z = 37 − 17 = 20."),
  ("Сколько нейтронов в ядре изотопа хлор-37? (Z = 17)", "Число нейтронов N = A − Z = 37 − 17 = 20."),
  ("How many neutrons are in a chlorine-37 nucleus? (Z = 17)", "The number of neutrons is N = A − Z = 37 − 17 = 20."),
  U([20, 17, 37, 18]), value=37 - 17)
T(C, "chem_inorganic", "easy",
  ("Қай теңдеу бейтараптану реакциясын көрсетеді?", "Бейтараптану – қышқыл мен негізден тұз бен су түзілуі: KOH + HNO₃. Қалғандары – орынбасу, айырылу және қосылу."),
  ("Какое уравнение описывает реакцию нейтрализации?", "Нейтрализация — реакция кислоты с основанием с образованием соли и воды: KOH + HNO₃. Остальные — замещение, разложение и соединение."),
  ("Which equation shows a neutralisation reaction?", "Neutralisation is an acid and a base giving a salt and water: KOH + HNO₃. The others are displacement, decomposition and combination."),
  ["KOH + HNO₃ → KNO₃ + H₂O", "Fe + CuSO₄ → FeSO₄ + Cu", "2H₂O₂ → 2H₂O + O₂", "CaO + CO₂ → CaCO₃"])
T(C, "chem_inorganic", "advanced",
  ("Қай тұздың судағы ерітіндісі сілтілік орта береді?", "Na₂CO₃ – күшті негіз бен әлсіз қышқылдың тұзы, анионы гидролизденіп, OH⁻ түзеді. NH₄Cl ерітіндісі қышқыл, NaCl мен KNO₃ – бейтарап."),
  ("Водный раствор какой соли имеет щелочную среду?", "Na₂CO₃ — соль сильного основания и слабой кислоты, при гидролизе аниона образуются ионы OH⁻. Раствор NH₄Cl кислый, NaCl и KNO₃ — нейтральные."),
  ("Which salt gives an alkaline solution in water?", "Na₂CO₃ is a salt of a strong base and a weak acid; its anion hydrolyses and forms OH⁻. NH₄Cl gives an acidic solution, NaCl and KNO₃ neutral ones."),
  ["Na₂CO₃", "NaCl", "NH₄Cl", "KNO₃"])
T(C, "chem_inorganic", "medium",
  ("Қай оксид амфотерлі?", "ZnO қышқылдармен де, сілтілермен де әрекеттеседі. Na₂O мен CaO – негіздік, SO₃ – қышқылдық оксид."),
  ("Какой оксид амфотерный?", "ZnO реагирует и с кислотами, и со щелочами. Na₂O и CaO — основные оксиды, SO₃ — кислотный."),
  ("Which oxide is amphoteric?", "ZnO reacts with both acids and alkalis. Na₂O and CaO are basic oxides, SO₃ is acidic."),
  ["ZnO", "Na₂O", "CaO", "SO₃"])
T(C, "chem_organic", "easy",
  ("Полиэтилен алуға қолданылатын мономерді атаңыз.", "Этиленнің полимерленуі: nCH₂=CH₂ → (–CH₂–CH₂–)ₙ."),
  ("Из какого мономера получают полиэтилен?", "Полимеризация этилена: nCH₂=CH₂ → (–CH₂–CH₂–)ₙ."),
  ("Which monomer is polyethylene made from?", "Ethylene polymerises: nCH₂=CH₂ → (–CH₂–CH₂–)ₙ."),
  W(["Этилен", "Пропилен", "Ацетилен", "Стирол"], ["Этилен", "Пропилен", "Ацетилен", "Стирол"], ["Ethylene", "Propylene", "Acetylene", "Styrene"]))
T(C, "chem_general", "medium",
  ("Метандағы (CH₄) көміртектің массалық үлесін есептеңіз.", "M(CH₄) = 12 + 4 = 16 г/моль. ω(C) = 12/16 = 0,75 = 75%."),
  ("Вычислите массовую долю углерода в метане (CH₄).", "M(CH₄) = 12 + 4 = 16 г/моль. ω(C) = 12/16 = 0,75 = 75%."),
  ("Calculate the mass fraction of carbon in methane (CH₄).", "M(CH₄) = 12 + 4 = 16 g/mol, so ω(C) = 12/16 = 0.75 = 75%."),
  U([75, 20, 25, 80], "%"), value=12 / (12 + 4) * 100)
T(C, "chem_inorganic", "medium",
  ("Тұз ерітіндісіне сілті қосқанда қызыл қоңыр тұнба түзілді. Бұл қай зат?", "Fe³⁺ + 3OH⁻ → Fe(OH)₃↓ – қызыл қоңыр тұнба. Cu(OH)₂ көк, Mg(OH)₂ мен Al(OH)₃ ақ түсті."),
  ("При добавлении щёлочи к раствору соли выпал красно-бурый осадок. Какое это вещество?", "Fe³⁺ + 3OH⁻ → Fe(OH)₃↓ — красно-бурый осадок. Cu(OH)₂ голубой, Mg(OH)₂ и Al(OH)₃ белые."),
  ("Adding alkali to a salt solution gives a red-brown precipitate. What is it?", "Fe³⁺ + 3OH⁻ → Fe(OH)₃↓ is red-brown. Cu(OH)₂ is blue; Mg(OH)₂ and Al(OH)₃ are white."),
  ["Fe(OH)₃", "Cu(OH)₂", "Mg(OH)₂", "Al(OH)₃"])
T(C, "chem_general", "advanced",
  ("Реакцияның температуралық коэффициенті 2. Температураны 30 °C-қа арттырса, жылдамдық неше есе өседі?", "Вант-Гофф ережесі: γ^(Δt/10) = 2³ = 8 есе."),
  ("Температурный коэффициент реакции равен 2. Во сколько раз вырастет скорость при повышении температуры на 30 °C?", "Правило Вант-Гоффа: γ^(Δt/10) = 2³ = 8 раз."),
  ("A reaction has a temperature coefficient of 2. How many times faster is it after a 30 °C rise?", "Van 't Hoff's rule: γ^(Δt/10) = 2³ = 8 times."),
  U([8, 6, 9, 60], "есе", "раз", "times"), value=2 ** (30 // 10))
T(C, "chem_organic", "medium",
  ("Глюкозаның спирттік ашуы кезінде қандай өнімдер түзіледі?", "C₆H₁₂O₆ → 2C₂H₅OH + 2CO₂ (ашытқы ферменттері қатысында). Сүт қышқылы – сүтқышқылды ашудың өнімі."),
  ("Какие продукты образуются при спиртовом брожении глюкозы?", "C₆H₁₂O₆ → 2C₂H₅OH + 2CO₂ (под действием ферментов дрожжей). Молочная кислота — продукт молочнокислого брожения."),
  ("What are the products of the alcoholic fermentation of glucose?", "C₆H₁₂O₆ → 2C₂H₅OH + 2CO₂, catalysed by yeast enzymes. Lactic acid comes from lactic fermentation."),
  W(["Этанол және көмірқышқыл газы", "Сүт қышқылы", "Метанол және су", "Сірке қышқылы және сутек"], ["Этанол и углекислый газ", "Молочная кислота", "Метанол и вода", "Уксусная кислота и водород"], ["Ethanol and carbon dioxide", "Lactic acid", "Methanol and water", "Acetic acid and hydrogen"]))
T(C, "chem_general", "easy",
  ("Электртерістілігі ең жоғары элемент қайсы?", "Полинг шкаласы бойынша фтордың электртерістілігі ең жоғары – шамамен 4,0; оттектікі 3,4, хлордікі 3,2, азоттыкі 3,0."),
  ("У какого элемента самая высокая электроотрицательность?", "По шкале Полинга у фтора наибольшая электроотрицательность — около 4,0; у кислорода 3,4, у хлора 3,2, у азота 3,0."),
  ("Which element has the highest electronegativity?", "On the Pauling scale fluorine is highest at about 4.0; oxygen is 3.4, chlorine 3.2 and nitrogen 3.0."),
  W(["Фтор", "Оттек", "Хлор", "Азот"], ["Фтор", "Кислород", "Хлор", "Азот"], ["Fluorine", "Oxygen", "Chlorine", "Nitrogen"]))

B = "biology"
T(B, "bio_cell", "easy",
  ("Рибосоманың жасушадағы қызметі қандай?", "Рибосомада аРНҚ бойынша аминқышқылдарынан ақуыз синтезделеді (трансляция)."),
  ("Какова функция рибосом в клетке?", "На рибосомах по матрице иРНК из аминокислот синтезируется белок (трансляция)."),
  ("What is the function of ribosomes in a cell?", "Ribosomes build proteins from amino acids using mRNA as a template (translation)."),
  W(["Ақуыз синтездеу", "Жасуша ішінде ас қорыту", "ДНҚ сақтау", "Май жинақтау"], ["Синтез белка", "Внутриклеточное переваривание", "Хранение ДНК", "Накопление жиров"], ["Protein synthesis", "Digestion inside the cell", "Storing DNA", "Storing fats"]))
T(B, "bio_cell", "medium",
  ("Саңырауқұлақтардың жасуша қабырғасы негізінен қандай полисахаридтен тұрады?", "Саңырауқұлақтарда – хитин, өсімдіктерде – целлюлоза, бактерияларда – муреин. Гликоген – қор заты."),
  ("Из какого полисахарида в основном состоит клеточная стенка грибов?", "У грибов — хитин, у растений — целлюлоза, у бактерий — муреин. Гликоген — запасное вещество."),
  ("Which polysaccharide mainly makes up the cell wall of fungi?", "Fungi have chitin, plants cellulose and bacteria murein. Glycogen is a storage substance."),
  W(["Хитин", "Целлюлоза", "Гликоген", "Крахмал"], ["Хитин", "Целлюлоза", "Гликоген", "Крахмал"], ["Chitin", "Cellulose", "Glycogen", "Starch"]))
T(B, "bio_cell", "advanced",
  ("Фотосинтез кезінде бөлінетін оттек қай заттан түзіледі?", "Жарық сатысында су фотолизге ұшырап, оттек бөлінеді. Көмірқышқыл газы қараңғы сатыда глюкоза түзуге жұмсалады."),
  ("Из какого вещества образуется кислород, выделяемый при фотосинтезе?", "В световой фазе происходит фотолиз воды с выделением кислорода. Углекислый газ расходуется в темновой фазе на синтез глюкозы."),
  ("Which substance is the source of the oxygen released in photosynthesis?", "Water is split by light (photolysis) in the light stage, releasing oxygen. Carbon dioxide is used in the dark stage to make glucose."),
  W(["Су", "Көмірқышқыл газы", "Глюкоза", "Хлорофилл"], ["Вода", "Углекислый газ", "Глюкоза", "Хлорофилл"], ["Water", "Carbon dioxide", "Glucose", "Chlorophyll"]))
T(B, "bio_human", "medium",
  ("Қалқанша без гормонын түзуге қажет, жетіспесе жемсау (зоб) дамитын элемент қайсы?", "Тироксин құрамында йод бар. Йод жетіспегенде қалқанша без ұлғаяды, сондықтан тұзды йодтайды."),
  ("Какой элемент нужен для образования гормона щитовидной железы и при недостатке приводит к зобу?", "Йод входит в состав тироксина. При его нехватке щитовидная железа разрастается, поэтому соль йодируют."),
  ("Which element is needed to make thyroid hormone, so that a lack of it causes goitre?", "Thyroxine contains iodine. Without enough of it the thyroid enlarges, which is why salt is iodised."),
  W(["Йод", "Темір", "Кальций", "Фтор"], ["Йод", "Железо", "Кальций", "Фтор"], ["Iodine", "Iron", "Calcium", "Fluorine"]))
T(B, "bio_human", "medium",
  ("Адамның мойын омыртқаларының саны нешеу?", "Адам омыртқа жотасында 7 мойын, 12 кеуде, 5 бел, 5 сегізкөз омыртқасы бар."),
  ("Сколько шейных позвонков у человека?", "В позвоночнике человека 7 шейных, 12 грудных, 5 поясничных и 5 крестцовых позвонков."),
  ("How many cervical (neck) vertebrae does a human have?", "The human spine has 7 cervical, 12 thoracic, 5 lumbar and 5 sacral vertebrae."),
  U([7, 5, 12, 9]))
T(B, "bio_human", "medium",
  ("Мидың қай бөлімі қимыл үйлесімі мен тепе-теңдікті реттейді?", "Мишық қимылдарды үйлестіреді және тепе-теңдікті сақтайды. Сопақша ми тыныс алу мен жүрек соғуын реттейді."),
  ("Какой отдел мозга отвечает за координацию движений и равновесие?", "Мозжечок согласует движения и поддерживает равновесие. Продолговатый мозг регулирует дыхание и сердцебиение."),
  ("Which part of the brain controls coordination and balance?", "The cerebellum coordinates movement and keeps balance. The medulla oblongata regulates breathing and heartbeat."),
  W(["Мишық", "Сопақша ми", "Гипоталамус", "Гипофиз"], ["Мозжечок", "Продолговатый мозг", "Гипоталамус", "Гипофиз"], ["Cerebellum", "Medulla oblongata", "Hypothalamus", "Pituitary gland"]))
T(B, "bio_ecology", "medium",
  ("Қына қандай ағзалардың селбесуінен тұрады?", "Қынада саңырауқұлақ су мен минералды заттар береді, ал балдыр (немесе цианобактерия) фотосинтез жүргізеді."),
  ("Симбиоз каких организмов представляет собой лишайник?", "Гриб даёт воду и минеральные вещества, а водоросль (или цианобактерия) осуществляет фотосинтез."),
  ("A lichen is a symbiosis of which organisms?", "The fungus supplies water and minerals, while the alga (or cyanobacterium) photosynthesises."),
  W(["Саңырауқұлақ пен балдыр", "Мүк пен бактерия", "Екі түрлі балдыр", "Саңырауқұлақ пен мүк"], ["Гриба и водоросли", "Мха и бактерии", "Двух видов водорослей", "Гриба и мха"], ["A fungus and an alga", "A moss and a bacterium", "Two kinds of algae", "A fungus and a moss"]))
T(B, "bio_cell", "advanced",
  ("Ақуыз 120 аминқышқылынан тұрады. Оны кодтайтын аРНҚ бөлігінде (стоп-кодонсыз) неше нуклеотид бар?", "Бір аминқышқылын үш нуклеотид (триплет) кодтайды: 120 · 3 = 360."),
  ("Белок состоит из 120 аминокислот. Сколько нуклеотидов в кодирующем его участке иРНК (без стоп-кодона)?", "Одну аминокислоту кодируют три нуклеотида (триплет): 120 · 3 = 360."),
  ("A protein has 120 amino acids. How many nucleotides are in the mRNA section coding for it (without the stop codon)?", "Three nucleotides (a codon) code for one amino acid: 120 · 3 = 360."),
  U([360, 120, 40, 720]), value=120 * 3)
T(B, "bio_cell", "medium",
  ("Даун синдромының цитологиялық себебі қандай?", "Даун синдромында 21-хромосома үшеу болады, жалпы хромосома саны – 47. Бұл – геномдық мутация (трисомия)."),
  ("Какова цитологическая причина синдрома Дауна?", "При синдроме Дауна 21-я хромосома представлена тремя копиями, всего хромосом 47. Это геномная мутация (трисомия)."),
  ("What is the chromosomal cause of Down syndrome?", "There are three copies of chromosome 21, 47 chromosomes in all. This is a trisomy, a genomic mutation."),
  W(["21-хромосоманың артық көшірмесі", "X хромосоманың болмауы", "Гемоглобин геніндегі нүктелік мутация", "5-хромосома бөлігінің жойылуы"], ["Лишняя копия 21-й хромосомы", "Отсутствие X-хромосомы", "Точечная мутация гена гемоглобина", "Потеря участка 5-й хромосомы"], ["An extra copy of chromosome 21", "A missing X chromosome", "A point mutation in the haemoglobin gene", "Loss of part of chromosome 5"]))
T(B, "bio_ecology", "advanced",
  ("Жабық тұқымды өсімдіктердің қосарынан ұрықтануында екінші спермий орталық жасушамен қосылып не түзеді?", "Бірінші спермий жұмыртқа жасушаны ұрықтандырып, ұрық түзеді. Екіншісі диплоидті орталық жасушамен қосылып, триплоидті (3n) эндосперм береді."),
  ("Что образуется при двойном оплодотворении у покрытосеменных из слияния второго спермия с центральной клеткой?", "Первый спермий оплодотворяет яйцеклетку, образуется зародыш. Второй сливается с диплоидной центральной клеткой и даёт триплоидный (3n) эндосперм."),
  ("In the double fertilisation of flowering plants, what forms when the second sperm fuses with the central cell?", "The first sperm fertilises the egg and forms the embryo. The second fuses with the diploid central cell and gives triploid (3n) endosperm."),
  W(["Триплоидті эндосперм", "Диплоидті ұрық", "Гаплоидті тозаң", "Тұқым қабығы"], ["Триплоидный эндосперм", "Диплоидный зародыш", "Гаплоидная пыльца", "Семенная кожура"], ["Triploid endosperm", "Diploid embryo", "Haploid pollen", "Seed coat"]))

I = "informatics"
T(I, "inf_data", "medium",
  ("3A₁₆ он алтылық санын екілік жүйеге аударыңыз.", "Әр он алтылық цифр 4 битпен жазылады: 3 = 0011, A = 1010. 00111010₂ = 111010₂."),
  ("Переведите шестнадцатеричное число 3A₁₆ в двоичную систему.", "Каждая шестнадцатеричная цифра — 4 бита: 3 = 0011, A = 1010. 00111010₂ = 111010₂."),
  ("Convert the hexadecimal number 3A₁₆ to binary.", "Each hex digit is 4 bits: 3 = 0011, A = 1010, so 00111010₂ = 111010₂."),
  ["111010₂", "110101₂", "101010₂", "111100₂"], value=f"{0x3A:b}₂")
T(I, "inf_data", "advanced",
  ("RGB моделінде әр арнаға 8 бит бөлінсе, неше түсті кодтауға болады?", "Үш арна – 24 бит. 2²⁴ = 16 777 216 түс."),
  ("Сколько цветов можно закодировать в модели RGB, если на каждый канал отведено 8 бит?", "Три канала — 24 бита. 2²⁴ = 16 777 216 цветов."),
  ("How many colours can the RGB model encode with 8 bits per channel?", "Three channels make 24 bits, and 2²⁴ = 16,777,216 colours."),
  U([16777216, 65536, 256, 768]), value=2 ** (3 * 8))
T(I, "inf_algorithms", "medium",
  ("Python: print('algorithm'[2:5]) нені шығарады?", "Индекстер 0-ден басталады, соңғы индекс кірмейді: 2 – g, 3 – o, 4 – r."),
  ("Python: что выведет print('algorithm'[2:5])?", "Индексы начинаются с 0, правая граница не входит: 2 — g, 3 — o, 4 — r."),
  ("Python: what does print('algorithm'[2:5]) output?", "Indexes start at 0 and the end index is excluded: 2 is g, 3 is o, 4 is r."),
  ["gor", "lgo", "gori", "ori"], value="algorithm"[2:5])
T(I, "inf_data", "medium",
  ("Төрт логикалық айнымалысы бар өрнектің ақиқат кестесінде неше жол болады?", "Әр айнымалы 2 мән қабылдайды: 2⁴ = 16 жол."),
  ("Сколько строк в таблице истинности выражения с четырьмя логическими переменными?", "Каждая переменная принимает 2 значения: 2⁴ = 16 строк."),
  ("How many rows does the truth table of an expression with four logical variables have?", "Each variable takes 2 values, so there are 2⁴ = 16 rows."),
  U([16, 8, 4, 32]), value=2 ** 4)
T(I, "inf_systems", "easy",
  ("HTML-да гиперсілтеме жасайтын тегті таңдаңыз.", "Сілтеме <a href=\"…\">мәтін</a> түрінде жазылады. <img> – сурет, <p> – абзац, <table> – кесте."),
  ("Выберите тег HTML, создающий гиперссылку.", "Ссылка записывается как <a href=\"…\">текст</a>. <img> — изображение, <p> — абзац, <table> — таблица."),
  ("Which HTML tag creates a hyperlink?", "A link is written <a href=\"…\">text</a>. <img> is an image, <p> a paragraph and <table> a table."),
  ["<a>", "<img>", "<p>", "<table>"])
_s = [1, 2, 3]
_s.pop()
_s.append(4)
_s.pop()
T(I, "inf_algorithms", "advanced",
  ("Бос стекке ретімен 1, 2, 3 салынды, бір элемент алынды, 4 салынды, содан кейін екі элемент алынды. Соңғы алынған элемент қайсы?", "Стек LIFO қағидасымен жұмыс істейді: алдымен 3 алынады, стекте 1, 2, 4 қалады; сосын 4, соңында 2 алынады."),
  ("В пустой стек последовательно положили 1, 2, 3, извлекли один элемент, положили 4, затем извлекли два элемента. Какой элемент извлечён последним?", "Стек работает по принципу LIFO: сначала извлекается 3, остаются 1, 2, 4; затем извлекаются 4 и последним 2."),
  ("1, 2 and 3 are pushed onto an empty stack, one item is popped, 4 is pushed, then two items are popped. Which item is popped last?", "A stack is LIFO: 3 is popped first, leaving 1, 2, 4; then 4 is popped and finally 2."),
  U([2, 1, 3, 4]), value=_s.pop())
T(I, "inf_algorithms", "advanced",
  ("Python: c = 0; for i in range(4): for j in range(i): c += 1. Орындалғаннан кейін c неге тең (ішкі цикл сыртқысының ішінде)?", "Ішкі цикл 0, 1, 2, 3 рет орындалады: 0 + 1 + 2 + 3 = 6."),
  ("Python: c = 0; for i in range(4): for j in range(i): c += 1. Чему равно c после выполнения (второй цикл вложен в первый)?", "Внутренний цикл выполняется 0, 1, 2 и 3 раза: 0 + 1 + 2 + 3 = 6."),
  ("Python: c = 0; for i in range(4): for j in range(i): c += 1. What is c afterwards (the second loop is nested in the first)?", "The inner loop runs 0, 1, 2 and 3 times: 0 + 1 + 2 + 3 = 6."),
  U([6, 16, 10, 4]), value=sum(1 for i in range(4) for j in range(i)))
T(I, "inf_systems", "medium",
  ("DNS қызметі не істейді?", "DNS домендік атты (мысалы, example.com) сервердің IP-адресіне түрлендіреді."),
  ("Что делает служба DNS?", "DNS преобразует доменное имя (например, example.com) в IP-адрес сервера."),
  ("What does the DNS service do?", "DNS translates a domain name such as example.com into the server's IP address."),
  W(["Домендік атты IP-адреске түрлендіреді", "Файлдарды қысады", "Электрондық поштаны вирусқа тексереді", "Сымсыз желі сигналын күшейтеді"], ["Преобразует доменное имя в IP-адрес", "Сжимает файлы", "Проверяет почту на вирусы", "Усиливает сигнал беспроводной сети"], ["Translates a domain name into an IP address", "Compresses files", "Scans e-mail for viruses", "Boosts the wireless signal"]))
T(I, "inf_systems", "easy",
  ("Банк атынан жалған хат жіберіп, пайдаланушының құпиясөзін білуге тырысу қалай аталады?", "Фишинг – сенімді ұйым болып көрініп, жеке деректерді алдап алу. Спам – сұралмаған жаппай хат."),
  ("Как называется рассылка поддельных писем от имени банка с целью узнать пароль пользователя?", "Фишинг — выманивание личных данных под видом надёжной организации. Спам — массовая нежелательная рассылка."),
  ("What is it called when fake e-mails in a bank's name try to obtain a user's password?", "Phishing tricks people into giving personal data by posing as a trusted organisation. Spam is unwanted bulk mail."),
  W(["Фишинг", "Архивтеу", "Дефрагментация", "Шифрлау"], ["Фишинг", "Архивация", "Дефрагментация", "Шифрование"], ["Phishing", "Archiving", "Defragmentation", "Encryption"]))
T(I, "inf_algorithms", "medium",
  ("Python: [x for x in range(10) if x % 3 == 0] өрнегінің нәтижесі қандай?", "range(10) 0-ден 9-ға дейін. 3-ке қалдықсыз бөлінетіндері: 0, 3, 6, 9."),
  ("Python: каков результат выражения [x for x in range(10) if x % 3 == 0]?", "range(10) даёт числа от 0 до 9. На 3 без остатка делятся 0, 3, 6, 9."),
  ("Python: what is the result of [x for x in range(10) if x % 3 == 0]?", "range(10) gives 0 to 9. The numbers divisible by 3 are 0, 3, 6 and 9."),
  ["[0, 3, 6, 9]", "[3, 6, 9]", "[1, 2, 4, 5, 7, 8]", "[0, 1, 2, 3]"], value=str([x for x in range(10) if x % 3 == 0]))
