# Учебные работы за 7-й семестр

В репозитории собраны лабораторные работы и курсовой проект. У каждой дисциплины своя папка. Отчеты лежат рядом с исходниками, данными и примерами результатов.

## Дисциплины

| Дисциплина | Что лежит в папке |
| --- | --- |
| [Администрирование вычислительных сетей](Administrating_computing_networks/) | Отчеты ЛР 1-4, включая работу с DNS. |
| [Анализ данных и методы машинного обучения](Analysing_data_on_ml_methods/) | Отчеты ЛР 1-4, ноутбуки по лесным пожарам, распознаванию банкнот, цветов и классификации новостей. |
| [Компьютерное моделирование](Computer_Moduling/) | ЛР 1-5. Оптимизация, пуассоновские потоки, прогноз методом МНК и моделирование ОДУ в Simulink. |
| [Эволюционные методы программирования](Evolution_method_of_programming/) | Отчеты ЛР 1-8, разбор работ, исходники на Python и графики результатов. |
| [Программирование встраиваемых приложений](programming_embedded_application/) | Курсовой проект калькулятора на STM32, схема подключения, фотографии стенда и пояснительная записка. |
| [Теория вычислительных процессов](Theory_of_computing_processes/) | Отчеты ЛР 1-5, Java-код для ЛР 1-3 и схема конечного автомата для ЛР 4. |
| [UX/UI](UX_UI/) | Отчеты ЛР 1-9, проект Blender для ЛР 6 и проекты Qt для ЛР 7-9. |

## Компьютерное моделирование

- **ЛР 1.** Линейное программирование и простейшая вариационная задача. [Отчет](Computer_Moduling/4331_СмирновКА_ЛР1.docx) и [расчетная таблица](Computer_Moduling/4331_СмирновКА_ЛР1_задача2.xlsx).
- **ЛР 2.** Суперпозиция пуассоновских потоков. [Ноутбук](Computer_Moduling/Comp_moduling_2.ipynb) и [отчет](Computer_Moduling/4331_СмирновКА_ЛР2_КМ.pdf).
- **ЛР 3.** Аппроксимация и прогноз методом наименьших квадратов. [Ноутбук](Computer_Moduling/Comp_moduling_3.ipynb), [отчет Word](Computer_Moduling/4331_СмирновКА_ЛР3_КМ.docx), [памятка PDF](Computer_Moduling/КМ_ЛР3_МНК_Памятка_к_защите.pdf) и [учебные слайды](Computer_Moduling/КМ_ЛР3_МНК_Разбор.pptx).

В ЛР 3 используется вариант 25. Данные за январь-июль 2017 года записаны в ноутбуке. Подбор идет по первым шести месяцам, июль используется для валидации. После проверки модель уточняется по всем семи месяцам для прогноза на август.

Открой ноутбук в Jupyter или Google Colab и запусти ячейки сверху вниз. Для ЛР 3 нужны `numpy`, `pandas` и `matplotlib`. Для ЛР 2 дополнительно нужен `scipy`.

**ЛР 4.** Численное решение ОДУ в MATLAB и Simulink R2015b. [Проект и инструкция](Computer_Moduling/LR4/README.md), [отчет](Computer_Moduling/4331_СмирновКА_ЛР4_КМ.docx) и [результаты](Computer_Moduling/LR4/results/).

**ЛР 5.** Моделирование динамических систем и управления, вариант 25. [Проект и инструкция](Computer_Moduling/LR5/README.md), [итоговый отчет](Computer_Moduling/4331_СмирновКА_ЛР5_КМ_итог.docx) и [графики и таблицы](Computer_Moduling/LR5/results/). Для запуска открой проект LR5 в MATLAB и Simulink и выбери нужную схему по инструкции.
## Теория вычислительных процессов

- **ЛР 4.** Конечный автомат. [Отчет](Theory_of_computing_processes/4331_СмирновКА_ЛР4.docx), [схема PNG](Theory_of_computing_processes/Graph_automat.png) и [редактируемая схема Draw.io](Theory_of_computing_processes/Graph_automat.drawio).

- [Отчет по ЛР 5](Theory_of_computing_processes/4331_СмирновКА_ЛР5.docx).

## Как запустить

### Java: теория вычислительных процессов

Команды рассчитаны на PowerShell и JDK 17 или новее. Выполняй каждый пример из корня репозитория.

**ЛР 1.** Сравнение итеративного и рекурсивного вычисления.

```powershell
$out = Join-Path $env:TEMP 'tvp-lr1-classes'
javac -encoding UTF-8 -d $out Theory_of_computing_processes/Labwork1.java
java -cp $out ru.tvp.lr1.Labwork1
```

**ЛР 2.** Машина Тьюринга. Пример вычисляет произведение двух чисел в унарной записи. Протокол с шагами сохраняется в указанный файл.

```powershell
Push-Location Theory_of_computing_processes/LR2
$out = Join-Path $env:TEMP 'tvp-lr2-classes'
javac -encoding UTF-8 -d $out src/main/java/ru/tvp/lr/Labwork2.java src/main/java/ru/tvp/lr/Main.java
java -cp $out ru.tvp.lr.Main (Join-Path $env:TEMP 'tvp-lr2-result.txt')
Pop-Location
```

**ЛР 3.** Система Поста. Скопируй входной файл во временную папку, чтобы сохранить новый протокол рядом с копией.

```powershell
$sample = Join-Path $env:TEMP 'tvp-lr3'
New-Item -ItemType Directory -Force $sample | Out-Null
$root = 'Theory_of_computing_processes/LR3/src/main/java'
Copy-Item "$root/resources/instruction_for_lab3.txt" $sample
javac -encoding UTF-8 -d "$sample/classes" "$root/ru/tvp/lr/Labwork3.java" "$root/ru/tvp/lr/Main.java"
java -cp "$sample/classes" ru.tvp.lr.Main "$sample/instruction_for_lab3.txt"
```

### Ноутбуки и Python

- ЛР 4 по анализу данных: [классификация новостей AG News](Analysing_data_on_ml_methods/AG_News_LR4.ipynb), [отчет](Analysing_data_on_ml_methods/4331_СмирновКА_ЛР4.docx) и [разбор кода и защиты](Analysing_data_on_ml_methods/ЛР4_Разбор_кода_и_защиты.md). Запусти ячейки в Colab или Jupyter сверху вниз.

- Ноутбуки `.ipynb` можно открывать в Jupyter или Google Colab. Для [Banknote_LR2_V9.ipynb](Analysing_data_on_ml_methods/Banknote_LR2_V9.ipynb) загрузи [CSV варианта 9](Analysing_data_on_ml_methods/V9_classification_lr3.csv), когда ноутбук попросит файл.
- Для ЛР 3 по анализу данных открой [ноутбук по классификации цветов](Analysing_data_on_ml_methods/Flower_CNN_LR3.ipynb) в Colab или Jupyter с TensorFlow. Если локальных копий нет, ноутбук скачает фотографии и веса MobileNetV2. Результаты описаны в [отчете](Analysing_data_on_ml_methods/4332_СмирновКА_ЛР3.docx).
- Для [скрипта по эволюционным методам](Evolution_method_of_programming/main_2evolute.py) нужны пакеты `numpy`, `matplotlib` и `pymoo`.
- ЛР 3-8 по эволюционным методам запускаются отдельно. Для ЛР 5-8 доступен запуск без окон с параметром --no-gui. [Команды и зависимости](Evolution_method_of_programming/python_labs/README.md).
- В ЛР 6-8 разобраны муравьиный алгоритм, рой частиц и подбор коэффициентов COCOMO. [Разбор ЛР 5-8 (PDF)](Evolution_method_of_programming/Разбор_ЛР_5–8.pdf).
- Сохраненные результаты: [график ЛР 3](Evolution_method_of_programming/python_labs/lab3_results.png), [поверхности ЛР 4](Evolution_method_of_programming/python_labs/lab4_surfaces.png), [дерево выражения ЛР 4](Evolution_method_of_programming/python_labs/lab4_tree.png), [зависимости ЛР 5](Evolution_method_of_programming/python_labs/lab5_dependencies.png) и [популяция ЛР 5](Evolution_method_of_programming/python_labs/lab5_population.png).

### UX/UI и курсовой проект

- В UX/UI открой файл `.blend` из ЛР 6 в Blender. Для ЛР 7-9 открой `CMakeLists.txt` нужной работы в Qt Creator с Qt 6. Для ЛР 7-8 нужен Qt Widgets, для ЛР 9 - Qt Quick и Quick Controls 2.
- Курсовой проект [калькулятора STM32F103C8T6](programming_embedded_application/Calculator_Keil/) открывается в Keil µVision. Настройка пакетов, сборка и проверка на плате описаны в [инструкции проекта](programming_embedded_application/Calculator_Keil/README.md).
- К курсовому проекту приложены [схема подключения](programming_embedded_application/Схема_подключения.png), [фото стенда](programming_embedded_application/full_stand.jpg), [финальная пояснительная записка](programming_embedded_application/Пояснительная_записка_Калькулятор_финал.docx) и [PDF записки](programming_embedded_application/4331_СмирновКА_Пояснительная_записка_Калькулятор.pdf).
