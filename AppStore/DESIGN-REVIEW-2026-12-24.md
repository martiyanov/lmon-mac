# lmon for macOS — независимое GPT-ревью дизайна, 24.12.2026

Модель: Codex CLI `gpt-5.6-sol`, reasoning high, read-only, изображения приложены.
Материалы: скриншот App Store 1440×900, сырой попап 840×1362, текст App Store-описания.

## Итог

- Первое ревью: **NO-GO** — P0: на скриншоте и в описании была CPU temperature, хотя
  в App Store-сборке её нет; скрытое значение Swap; мелкий/бледный текст; моноширинный
  шрифт везде; перегруженная композиция.
- После правок: **P0 закрыты, блокеров нет, GO**.
- Итоговый скриншот и описание отправлены с build 0.2.0 (4) 24.12.2026 10:55 (build 3 был отозван; build 4 — та же дизайн-сборка с исправлением запуска встроенного TUI).

## Первое ревью (до правок)

## Вердикт

**В текущем виде не отправлять.** Формально `screenshot-1440x900.png` подходит: 1440×900, RGB, без alpha — это разрешённый Apple размер для Mac. Один скриншот также допустим, и здесь действительно показан интерфейс приложения, а не только рекламный постер. [Apple Screenshot Specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/), [Guideline 2.3.3](https://developer.apple.com/help/app-review/guideline-reference/2-3-3-screenshots/)

Но перед загрузкой есть два блокера точности metadata:

- На скриншоте показано `temp 63°`, хотя в App Store-сборке температура недоступна.
- Описание одновременно обещает `CPU temperature when available` и затем сообщает, что в этой версии её нет.

Это прямой риск по 2.3 Accurate Metadata. После устранения P0 и коррекции текста кандидат можно отправлять.

| Критерий | Оценка | Причина |
|---|---:|---|
| Нативность / HIG | **6/10** | Системная палитра удачна, но моноширинный шрифт почти везде, самодельный `×`, неочевидный CTA и слабый вторичный текст снижают ощущение macOS |
| Читаемость / иерархия | **7/10** | Главный статус и карточка читаются хорошо; подписи графиков и футер слишком бледные, интерфейс мелковат в App Store-превью |
| Убедительность | **6/10** | Обещание понятно, но не показаны menu-bar gauges — центральный объект продукта; присутствуют противоречивые данные |
| Качество текста | **5/10** | Хорошая основная идея, но много внутреннего жаргона, неловких конструкций и противоречие про temperature |

## P0 — исправить до отправки

1. **Удалить `temp 63°` из App Store-скриншота.**  
   Скриншот должен быть сделан именно из App Store-конфигурации или точно её воспроизводить. Apple требует, чтобы screenshots отражали фактический интерфейс текущей версии.

2. **Убрать CPU temperature из публичного описания этой сборки.**  
   Фразы `CPU temperature when available` и `the Mac App Store version ... is not available here` конфликтуют. Не стоит рекламировать отсутствующую функцию, а потом объяснять её отсутствие.

3. **Снять финальный кадр после заполнения истории.**  
   Сейчас интерфейс говорит `last 13 samples`, а описание — `last 30 samples`. Это не дефект продукта, но текущий рекламный файл выглядит снятым сразу после запуска. Для отправки дождаться 30 значений. Если интервал действительно равен секунде, понятнее `Last 30 seconds`; иначе оставить `Last 30 samples`.

4. **Разрешить противоречие Swap.**  
   Attention-карточка показывает `77% Swap usage`, но плитка ниже — `Swap — on disk`. Для пользователя это выглядит как отсутствующее или сломанное значение. Плитка должна показывать тот же `77% used` либо иное явно объяснимое значение.

## P1 — заметно улучшит кандидат

### Контраст

По пикселям предоставленного WebP приблизительно:

- `last 13 samples` — около `#B7B7B7` на `#FDFDFD`: примерно **1.97:1**;
- вторичные секционные подписи — около `#A8A8A8` на `#EBEBEB`: примерно **1.99:1**;
- маленький warning-orange — около `#AE4C00` на tinted-фоне: примерно **4.0:1**.

Первые два значения явно слишком слабые для текста 10–11 pt. Минимальный размер 10 pt сам по себе проблему не решает: Apple рекомендует одновременно увеличивать размер или контраст и избегать слишком лёгкого мелкого текста. [Apple HIG: Typography](https://developer.apple.com/design/human-interface-guidelines/typography), [Color](https://developer.apple.com/design/human-interface-guidelines/color/)

Конкретно:

- на белых карточках сделать подписи не светлее примерно `#757575`;
- на фоне `#EBEBEB` — не светлее примерно `#6A6A6A`;
- `WARNING` и пояснение на tinted-фоне затемнить либо оставить текст `labelColor`, используя orange только для ромба, процента и рамки;
- подписи графиков и футер в маркетинговом кадре держать не меньше **11 pt / 22 px в сыром 2× файле**.

### Композиция 1440×900

- Сейчас popup занимает приблизительно **472×763 px**, то есть только треть ширины; при уменьшении картинки в поисковой выдаче его подписи почти исчезнут.
- Увеличить popup примерно до **500×810 px**, сохранив правый край около текущего и поставив окно примерно на `y=45`. Это даст около 45 px сверху и снизу.
- Тень выглядит тяжелее нативной и визуально загрязняет большую область справа. Уменьшить blur/видимый радиус приблизительно на **25%**, сохранив мягкий вертикальный offset.
- Поскольку это единственный скриншот menu-bar приложения, желательно показать хотя бы реальный фрагмент menu bar высотой порядка **40–50 px** с gauge и привязкой popup. Сейчас центральная особенность заявлена текстом, но не показана.

### Popup

- `Warning` в заголовке и `WARNING` в карточке повторяют одно и то же. Это не блокер: глобальный verdict и severity карточки можно оставить, но второй ромб не добавляет информации.
- `load 8` не объясняет, что именно измерено и за какой период.
- `wide internet · narrow gateway` выглядит как служебная легенда разработчика. Понятнее `wide = internet · narrow = gateway`.
- Синий `lmon →` похож на primary action, но назначение непонятно. `Open lmon…` или `Open Terminal View…` точнее — в зависимости от фактического действия.
- `×` и `Esc · close` дублируют закрытие; кроме того, маленький текстовый `×` выглядит менее нативно, чем обычное поведение popover.
- Сплошной SF Mono создаёт технический характер, но ухудшает нативность и экономию места. Компромисс: системный шрифт для заголовков, пояснений и кнопок; mono оставить числам и графикам.

## Текст на скриншоте

`Loud when it matters` — не review-блокер, но может обещать звук или уведомления, которых в представленном описании нет. `attention card` — внутренний термин дизайн-системы, а не пользовательская ценность.

Предлагаемая замена:

> **Quiet by default.  
> Clear when it matters.**

Основной абзац:

> A lightweight menu bar system monitor for CPU, memory, swap, disk, and network latency. Click the gauges for recent CPU and ping history and a clear You → Gateway → Internet check.

Малый абзац:

> When a metric crosses its threshold, lmon highlights it and explains why. Everything else stays quiet.

`lmon for macOS` и домен можно оставить.

## App Store-описание

Первые строки сейчас атмосферные, но плохо определяют категорию продукта. Apple считает первое предложение самым важным и рекомендует короткий информативный абзац, затем основные возможности. [Creating Your Product Page](https://developer.apple.com/app-store/product-page/)

Более точная версия:

> lmon is a lightweight menu bar system monitor for CPU, memory, swap, disk, and network latency.
>
> Five-segment gauges give you an at-a-glance view. Hover over them for a combined tooltip, or click to open the system pulse popup with recent CPU and ping history, RAM, swap, disk, and a You → Gateway → Internet check.
>
> When everything is normal, lmon stays quiet. If a metric crosses its threshold, lmon highlights it and explains the reason and limit. Choose the indicators you want and change their order in Settings.
>
> No account, ads, subscriptions, analytics, or data collection. lmon runs locally on your Mac. Its only network traffic is ICMP connectivity checks to your gateway and 8.8.8.8.
>
> The popup can also open the included lmon terminal app.

Что убрать:

- `CPU temperature when available`;
- объяснение про Homebrew/GitHub-сборки;
- `lmon 1.57.4 is included` — версия быстро устаревает и больше подходит для release notes;
- `tinted attention card`;
- `full lmon terminal app`, если слово `full` подразумевает, что App Store-приложение неполноценное.

Для keywords-поля, не для набивки описания: `system monitor,menu bar,CPU,memory,swap,disk,network,latency,ping`.

## Топ-5 правок с максимальной отдачей

1. Переснять App Store-конфигурацию без `temp 63°`, после заполнения всех 30 samples.
2. Исправить несогласованность `Swap 77%` / `— on disk`.
3. Усилить мелкий текст: минимум 11 pt в кадре, ориентиры `#757575` на белом и `#6A6A6A` на сером фоне.
4. Увеличить popup с примерно 472×763 до 500×810 px и ослабить тень примерно на 25%.
5. Заменить headline на `Quiet by default. Clear when it matters.` и использовать сокращённое описание без temperature, Homebrew/GitHub и `attention card`.

## Риски App Review

- **Высокий:** недоступная CPU temperature на скриншоте и противоречивое описание.
- **Повторный entitlement-риск:** Apple определяет `com.apple.security.network.server` как разрешение слушать входящие соединения. Поэтому его наличие даже только в helper может снова привлечь автоматическую или ручную проверку. В Review Notes нужно точно указать бинарник helper, фиксированные назначения ping, отсутствие сетевого сервиса/listening socket и воспроизводимое объяснение, почему `network.client` недостаточно. [Apple: network.server entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.network.server)
- Claim `only network traffic` должен буквально совпадать с поведением всех вложенных бинарников.
- `No data collection` должно совпадать с App Privacy answers.
- `Loud` и `attention card` сами по себе не нарушают правила; первый создаёт неверное ожидание, второй просто ухудшает текст.
- Упоминание Homebrew/GitHub, вероятно, не является самостоятельным нарушением, но отвлекает от App Store-сборки и подчёркивает её ограничения.

## Что оставить

- Размер и формат 1440×900 RGB без alpha.
- Светлый нейтральный фон; отдельный dark screenshot не обязателен.
- Семантику зелёный / оранжевый / красный и системный blue accent.
- Геометрию attention-карточки, тонкую рамку и явное число `77%`.
- Три компактные плитки RAM / Swap / Disk.
- Структуру CPU → Memory & Storage → Network Checks.
- Общий принцип «спокойно в норме, заметно при проблеме».
- Один скриншот допустим; не нужно добавлять пустые изображения ради количества.
## Финальная проверка (после правок)

1. **P0 закрыты — да:**

- CPU temperature отсутствует в скриншоте и описании.
- История заполнена: 30 samples / 30 pings.
- Swap согласован: 75% в карточке и плитке, значение видно.
- Метаданные описывают показанную App Store-конфигурацию.

2. **P0/P1-блокеров в предоставленных материалах нет.** Формат 1440×900 PNG допустим для Mac, одного скриншота достаточно; интерфейс приложения явно показан. [Apple Screenshot Specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/), [Guideline 2.3.3](https://developer.apple.com/help/app-review/guideline-reference/2-3-3-screenshots/)

3. **GO.** Ключевые проблемы точности, контраста, иерархии, типографики и нативности исправлены. Можно отправлять — при условии, что утверждения про отсутствие сбора данных и единственный ICMP-трафик буквально соответствуют сборке и App Privacy answers.

4. После публикации:

- Добавить второй скриншот с реальными menu-bar gauges и tooltip — для конверсии, не для Review.
- Унифицировать терминологию Swap: `75% used` будет понятнее, чем `75% on disk`, если это один показатель.
- Проверить читаемость мелких подписей на реальной странице App Store; при необходимости немного укрупнить их в следующей итерации.