<p align="center">
  <img src="docs/images/cover.jpg" alt="Molti для iOS с маскотом Мольти" width="100%" />
</p>

<h1 align="center">Molti для iOS</h1>

<p align="center">
  Нативный iOS-клиент <a href="https://t.me/moltiapp_bot">Molti</a> на Swift и SwiftUI.<br/>
  Две профессии (UX/UI и QA), бесплатно, без рекламы навсегда, на русском и английском, работает полностью оффлайн.
</p>

<p align="center">
  <a href="https://github.com/cybertatar/molti-ios/releases/latest"><img src="https://img.shields.io/badge/Release-v2.0.0-2563EB?style=for-the-badge" alt="Release v2.0.0" /></a>
  <img src="https://img.shields.io/badge/iOS-18%2B%20%7C%20Liquid%20Glass-111827?style=for-the-badge" alt="iOS 18+" />
  <img src="https://img.shields.io/badge/Languages-RU%20%2F%20EN-10B981?style=for-the-badge" alt="RU / EN" />
  <a href="https://t.me/moltiapp_bot"><img src="https://img.shields.io/badge/Telegram-%40moltiapp__bot-0088CC?style=for-the-badge&logo=telegram&logoColor=white" alt="Telegram @moltiapp_bot" /></a>
  <a href="https://t.me/daniiltyncherov"><img src="https://img.shields.io/badge/Канал-%40daniiltyncherov-0F172A?style=for-the-badge&logo=telegram&logoColor=white" alt="Канал автора" /></a>
</p>

---

<p align="center">
  <img src="docs/images/screens.png" alt="Экраны Molti: прогресс и маршрут, учебник с макетами, QA и UX/UI треки, разбор и Мольти" width="100%" />
</p>

<p align="center">
  <sub>Прогресс и маршрут &nbsp;·&nbsp; Учебник с живыми макетами &nbsp;·&nbsp; QA и UX/UI треки &nbsp;·&nbsp; Разбор ошибок и Мольти</sub>
</p>

## Что внутри

- **Полная база знаний оффлайн:** 37 тем (25 UX/UI + 12 QA), 226 уроков, 2 300+ вопросов и 613+ векторных макетов работают даже в самолёте и метро. Все ссылки на первоисточники (NN/g, Apple HIG, Material 3, W3C, Figma Help, ISTQB 4.0) проверены.
- **8 интерактивных механик:** выбор ответа, выбор макета, тап по проблемной зоне, поиск всех проблем, сортировка, сопоставление пар, слайдер и множественный выбор.
- **5-ступенчатый маршрут**, **6-осевой радар навыков** и честный **экзамен по выбранной профессии** (UX/UI или QA).
- **12 коллекционных 3D-наград** (их можно крутить пальцем), интервальное повторение ошибок, календарь, заморозка стрика и умный двуязычный поиск (понимает русский, английский и сбитую раскладку).
- **Анимированный маскот Мольти:** покадровые эмоции с плавными переходами на экране результатов и живая пасхалка с вытеканием из Dynamic Island при оверскролле.
- **Сбалансированные варианты ответов:** длина вариантов выровнена во всех темах на RU и EN, чтобы правильный ответ нельзя было угадать визуально.
- **Нативные штуки iOS:** дизайн с Liquid Glass (iOS 26+), звуковая и тактильная обратная связь, 2 виджета («Стрик и Мольти» и «Календарь активности»), шеринг карточек, поиск через Spotlight и синхронизация прогресса с [`@moltiapp_bot`](https://t.me/moltiapp_bot).

---

## Как поставить на iPhone без App Store

Пока мы собираем на платную лицензию Apple Developer (\$99/год), чтобы выложить приложение в App Store и TestFlight, его можно поставить напрямую на любой iPhone (iOS 18+) абсолютно бесплатно.

Сразу честно предупреждаю: Apple не любит установку приложений в обход App Store, поэтому бесплатный сертификат живёт **7 дней**, а при первой настройке встречаются специфические капризы серверов Apple. Ниже максимально подробная инструкция, в которой собраны **все реальные грабли**, через которые прошли сами, и показано, как их обойти за пару кликов.

<p align="center">
  <img src="docs/images/choose-method.svg" alt="Сравнение SideStore и AltStore Classic" width="100%" />
</p>

- Хочешь поставить один раз и дальше **не зависеть от компьютера** (автопродление ночью прямо на iPhone)? Выбирай **[Способ 1. SideStore](#способ-1-sidestore-компьютер-нужен-только-один-раз)**.
- Компьютер (Mac или Windows) и так часто стоит дома в том же Wi-Fi, и хочется **минимум телодвижений без WireGuard и серверов**? Листай сразу к **[Способу 2. AltStore Classic](#способ-2-altstore-classic-проще-без-wireguard-и-anisette)**.

---

## Способ 1. SideStore (компьютер нужен только один раз)

<p align="center">
  <img src="docs/images/how-sidestore-works.svg" alt="Как работает SideStore на iPhone" width="100%" />
</p>

### Что понадобится заранее

- iPhone с iOS 18 или новее и подключённый **Wi-Fi** (SideStore работает только по Wi-Fi, на мобильном интернете подпись не пройдёт).
- Компьютер (Mac, Windows или Linux) и USB-кабель (нужны только на первые 5 минут).
- Твой обычный **Apple ID** и пароль от него (подходит бесплатный аккаунт).
- Приложение **WireGuard** из App Store на iPhone.

> **Почему WireGuard, а не StosVPN / LocalDevVPN?** Apple удалила StosVPN и LocalDevVPN из App Store. Сейчас самый надёжный бесплатный способ поднять локальный loopback-туннель на iPhone: официальный WireGuard + файл `SideStore.conf`. Трафик никуда наружу не уходит, это чисто локальная петля внутри телефона.

---

### Шаг 1. Настраиваем локальный туннель WireGuard на iPhone

1. Установи бесплатный **WireGuard** из App Store на iPhone.
2. Скачай официальный файл конфигурации **`SideStore.conf`** прямо на iPhone (или на комп и перекинь по AirDrop):
   - Прямая ссылка: [SideStore.conf](https://github.com/SideStore/SideStore/releases/download/0.3.1/SideStore.conf)
3. Открой **WireGuard** -> нажми **`+`** в правом верхнем углу -> **Создать из файла или архива** -> выбери скачанный `SideStore.conf`.
4. iOS спросит разрешение добавить конфигурацию VPN -> нажми **Разрешить** и подтверди Face ID.
5. Пока **не включай** тумблер, он понадобится на шаге 4.

---

### Шаг 2. Ставим SideStore на iPhone с компьютера (через iLoader)

Это единственный шаг, где нужен кабель.

1. Скачай утилиту **iLoader** с официального сайта [iloader.app](https://iloader.app/) (или со страницы [GitHub Releases](https://github.com/nab138/iloader/releases/latest)).
   - **Если ты из РФ и браузер обрывает скачивание `.dmg` или macOS пишет «The disk image is corrupted»:** файл просто не докачался с серверов GitHub. На Mac скачай его одной командой в Терминале с проверкой целостности (если снова оборвётся, включи на Mac VPN на 10 секунд):
     ```bash
     rm -f ~/Downloads/iloader.dmg && curl -fL --retry 5 -o ~/Downloads/iloader.dmg https://github.com/nab138/iloader/releases/latest/download/iloader-darwin-universal.dmg && open ~/Downloads/iloader.dmg
     ```
   - Перетащи **iloader** в папку «Программы» (Applications). Если macOS ругнётся на неизвестного разработчика, сними карантин командой:
     ```bash
     xattr -cr /Applications/iloader.app && open /Applications/iloader.app
     ```
2. Подключи iPhone к компьютеру кабелем, разблокируй экран и нажми **Доверять**, если iOS спросит.
3. Открой **iLoader** и войди в свой **Apple ID** (обычный пароль от Apple ID, не «пароль приложения»).
   - **Если выскочила ошибка `Auth error -22406`:** дело не в пароле! Зайди в iLoader -> **Settings (шестерёнка)** -> **Anisette Server** -> переключи сервер с текущего на **SideStore (.io)** или **iloader**. Если на компе был включён VPN, выключи его (или наоборот включи) и войди снова.
4. Выбери свой iPhone и нажми установку **SideStore**.
   - **Если упало с ошибкой `error sending request for url (https://developerservices2.apple.com/...)`:** нажми кнопку повтора 1-2 раза; если не помогает, переключи состояние VPN на компьютере (включи или выключи) и повтори.
   - iLoader сам поставит SideStore и зальёт **pairing-файл** в телефон. После успеха кабель можно отключать.

---

### Шаг 3. Разрешаем запуск на iPhone

1. Открой на iPhone **Настройки -> Основные -> VPN и управление устройством**.
2. В разделе «Приложение разработчика» нажми на свой Apple ID -> **Доверять** -> подтверди.
3. Если у тебя ещё не включён Режим разработчика: **Настройки -> Конфиденциальность и безопасность -> Режим разработчика** -> включи тумблер (телефон перезагрузится, после перезагрузки подтверди включение).

---

### Шаг 4. Самый важный шаг: настраиваем SideStore перед входом

Если просто открыть SideStore и сразу нажать «Sign in», с вероятностью 90% ты поймаешь ошибки `-45063`, `503 Apple`, `-1001` или `could not determine this device's UDID`. Чтобы обойти всё это сразу, сделай **ровно 4 настройки** по шпаргалке ниже:

<p align="center">
  <img src="docs/images/sidestore-settings-cheatsheet.svg" alt="Шпаргалка по настройкам SideStore" width="100%" />
</p>

1. Открой **SideStore** (если сразу вылезло окно входа в Apple ID, нажми **Close** слева сверху).
2. Перейди во вкладку **Settings** (внизу справа) -> **Advanced Settings** -> **User Customizations**:
   - **Включи `EMProxy (WireGuard) Server`** (критично! В новых версиях SideStore режим WireGuard выключен по умолчанию, без этого тумблера SideStore не увидит UDID телефона).
   - **Выключи `On-Device Anisette`** (часто зависает с ошибкой `-45063`).
   - Нажми **`Reset adi.pb`** (если спросит про `Keep Headers`, сними галочку -> подтверди).
3. Вернись в **Settings** -> **Anisette Servers**:
   - **Выключи `Enable Auto Rotation`**.
   - Выбери **Custom** и впиши рабочий сервер:
     ```text
     https://mac-ani.jkcoxson.com
     ```
     *(резервный сервер: `https://ani.sidestore.io`)*
4. **Полностью закрой SideStore** (смахни вверх из многозадачности).
5. Включи **Wi-Fi**, открой **WireGuard** и **включи тумблер `SideStore`**.
6. Открой **SideStore** -> **Settings -> Sign in with Apple ID** -> войди в аккаунт.
   - **Лайфхак для РФ (если при входе вылез таймаут `CFNetwork -1001`):** для самого логина в Apple ID локальный WireGuard не обязателен. Выключи WireGuard `SideStore`, включи свой обычный VPN на iPhone на 20 секунд, войди в Apple ID, затем выключи обычный VPN и включи обратно WireGuard `SideStore`.
7. Зайди во вкладку **My Apps** и нажми **Refresh All** (или зелёную кнопку `7 days` рядом с SideStore), чтобы SideStore обновил сам себя.

---

### Шаг 5. Добавляем наш каталог и ставим Molti

*(Проверь, что Wi-Fi и тумблер `SideStore` в WireGuard сейчас включены!)*

1. В **SideStore** перейди во вкладку **Sources** (внизу) -> нажми **`+`** в правом верхнем углу.
2. Вставь ссылку на наш официальный источник:
   ```text
   https://raw.githubusercontent.com/cybertatar/molti-ios/main/sidestore/apps.json
   ```
3. Нажми **Add Source** -> появится источник **Molti (iOS)** с Мольти.
4. Открой его -> нажми **Molti** -> нажми **FREE** (или **Get**).
5. Если SideStore спросит про расширения (Extensions), обязательно выбери **Keep App Extensions**, чтобы заработали оба виджета на рабочем столе и экране блокировки.
6. Через 10-15 секунд приложение появится на экране «Домой». После установки тумблер `SideStore` в WireGuard можно выключить.

> **Про лимит бесплатного Apple ID:** Apple разрешает одновременно держать до **3 активных приложений** (1 слот занимает сам SideStore, остаётся 2 слота) и до **10 App ID в неделю**. Molti вместе с виджетом занимает 1 слот и 2 App ID.

---

### Шаг 6. Автопродление раз в неделю (настроил и забыл)

Чтобы сертификат никогда не протухал через 7 дней, не нужно собирать команду руками: мы уже сделали её за тебя.

<p align="center">
  <a href="https://www.icloud.com/shortcuts/c6c58d0fe35d44d09d49e8281a405efa">
    <img src="https://img.shields.io/badge/iCloud%20Shortcuts-Добавить%20готовую%20команду%20автопродления-2563EB?style=for-the-badge&logo=apple&logoColor=white" alt="Добавить готовую команду автопродления Molti" />
  </a>
</p>

1. Открой [эту ссылку](https://www.icloud.com/shortcuts/c6c58d0fe35d44d09d49e8281a405efa) прямо с iPhone и нажми **Добавить команду** (в первом и последнем шаге выбери свой профиль **`SideStore`** из WireGuard).
2. Проверь работу один раз при включённом Wi-Fi: просто нажми на карточку команды (если iOS спросит разрешение для SideStore, нажми **Всегда разрешать**).
3. Повесь её на расписание в приложении **«Команды»**:
   - Вкладка **Автоматизация** -> **`+`** -> **Время суток** (например, раз в неделю или ежедневно в удобное время, когда телефон на Wi-Fi) -> обязательно выбери **Немедленный запуск** -> **Далее**.
   - Выбери добавленную команду.

<p align="center">
  <img src="docs/images/shortcuts-automation-v2.svg" alt="Автоматизация в Командах iOS" width="100%" />
</p>

<details>
<summary>Если хочешь собрать эту команду вручную (5 действий)</summary>

1. **Настроить VPN:** `Подключить` -> `SideStore`.
2. **Открыть приложение:** `SideStore` *(нужно, чтобы проснулся EMProxy-сервер внутри SideStore)*.
3. **Ждать:** `3 секунды`.
4. **Refresh All Apps** (из раздела `SideStore`).
5. **Настроить VPN:** `Отключить` -> `SideStore`.

</details>

---

## Шпаргалка по ошибкам SideStore («Если что-то пошло не так»)

Всё ниже мы поймали лично во время тестов и проверили решения на живом iPhone:

| Что видишь на экране | Почему это произошло | Как починить за 20 секунд |
| --- | --- | --- |
| **`The disk image is corrupted`** при открытии `iloader.dmg` | Файл не докачался с серверов GitHub | Скачай через `curl -fL --retry 5` (команда в Шаге 2) или на 10 секунд включи VPN на компе |
| **`Auth error -22406`** в iLoader | Затупил выбранный Anisette-сервер или VPN на компе | В iLoader -> Settings -> смени **Anisette Server** (например, на `SideStore (.io)` или `iloader`) и переключи VPN на компе |
| **`error sending request for url (developerservices2.apple.com)`** | Apple сбросил соединение или прокси/VPN мешает | Нажми повтор 1-2 раза или переключи состояние VPN на компе |
| **`ADI native error (-45063): Pending ADI session`** | Включён глючный локальный On-Device Anisette | Выключи **On-Device Anisette**, нажми **Reset adi.pb** (без Keep Headers), перезапусти SideStore |
| **`503 Service Temporarily Unavailable` (`<center>Apple</center>`)** | Сервер Anisette отдаёт устаревшие заголовки или словил 503 | Выключи **Enable Auto Rotation**, поставь Custom `https://mac-ani.jkcoxson.com`, перезапусти SideStore |
| **`kCFErrorDomainCFNetwork error -1001`** | Таймаут до сервера Anisette (часто на Wi-Fi в РФ) | На время самого входа выключи WireGuard `SideStore`, включи обычный VPN на iPhone, войди в Apple ID, затем верни WireGuard |
| **`Anisette server returned -45061 (no usable account in emulator ADIB)`** | Слетел локальный кэш `adi.pb` после смены сервера | Нажми **Reset adi.pb**, перезапусти SideStore и войди снова |
| **`SideStore could not determine this device's UDID` (ошибка 1006)** | Выключен режим WireGuard (`EMProxy`) или старый pairing-файл | Включи **EMProxy (WireGuard) Server** в User Customizations! Если не помогло: в SideStore нажми **Reset Pairing File**, а в iLoader на компе нажми **Delete Stored Pairing -> Refresh -> Manage Pairing File -> Place In All Apps** |
| **`DeviceEndpointNotInitialized` / красная точка у `My Apps`** | После частых переключений VPN подвис локальный демон iOS `remotepairingd` | Просто **перезагрузи iPhone**, после перезагрузки включи тумблер `SideStore` в WireGuard (точка станет зелёной, и обновление сразу заработает) |

---

## Способ 2. AltStore Classic (проще, без WireGuard и Anisette)

Если SideStore кажется слишком замороченным, а Mac или Windows-компьютер и так часто включён дома в том же Wi-Fi, **AltStore Classic** ставится в 3 раза быстрее и поддерживает **точно такой же наш каталог `apps.json`**.

<p align="center">
  <img src="docs/images/altstore-flow.svg" alt="Установка через AltStore Classic" width="100%" />
</p>

1. Скачай **AltServer** на Mac или Windows с официального сайта: [altstore.io](https://altstore.io/).
2. Запусти AltServer (на Mac появится иконка ромбика в верхнем меню, на Windows в трее).
   - *Для Windows дополнительно понадобятся классические iTunes и iCloud с сайта Apple (не из Microsoft Store).*
3. Подключи iPhone к компьютеру кабелем -> кликни по иконке **AltServer** -> **Install AltStore -> твой iPhone** -> введи свой Apple ID и пароль.
4. На iPhone открой **Настройки -> Основные -> VPN и управление устройством** -> нажми на свой Apple ID -> **Доверять** (и включи Режим разработчика, если ещё не включён).
5. Открой **AltStore** на iPhone -> вкладка **Sources** -> **`+`** -> вставь ту же ссылку:
   ```text
   https://raw.githubusercontent.com/cybertatar/molti-ios/main/sidestore/apps.json
   ```
6. Найди **Molti**, нажми **Free** и выбери **Keep App Extensions**.

Готово! Пока компьютер и iPhone находятся в одной Wi-Fi сети, AltStore сам обновляет сертификат в фоне без провода.

---

## Синхронизация с Telegram-ботом

В приложении (во время онбординга или в **Настройки -> Синхронизация с Telegram**) можно привязать свой аккаунт из [`@moltiapp_bot`](https://t.me/moltiapp_bot) по одноразовому 6-значному коду, чтобы выбранная профессия, стрик, календарь и пройденные темы жили вместе.

---

## Как обновлять приложение

Ничего качать руками заново не нужно. Когда выходит новая версия, она автоматически появляется во вкладке **My Apps** в SideStore или AltStore: просто нажми **Update** (при включённом WireGuard для SideStore или в одном Wi-Fi с ПК для AltStore). Все прогресс, стрик и награды сохраняются.

---

<details>
<summary><strong>Для разработчиков: архитектура, сборка и тесты</strong></summary>

Проект состоит из трёх частей:
- `Packages/UXTrainerCore` (кроссплатформенное Swift 6 ядро: модели, контент RU/EN, интервальное повторение, стрик + заморозка, радар навыков, экзамен по профессии, 12 наград, поиск, `actor ProgressStore` и юнит-тесты).
- `UXTrainer` (нативное iOS-приложение на SwiftUI, iOS 18+, Liquid Glass на iOS 26+, `Bundle ID: design.tyncherov.molti`, схема `molti://`).
- `UXTrainerWidget` (два виджета `WidgetKit`: «Стрик и Мольти» и «Календарь активности»).

### Полезные команды

```bash
# 1. Экспортировать свежий контент, маскота и иллюстрации из репозитория Molti
node scripts/sync-content.mjs ../uxuieducationminiapp

# 2. Запустить юнит-тесты ядра
cd Packages/UXTrainerCore && swift test

# 3. Собрать неподписанный .ipa для SideStore / AltStore
./scripts/build-ipa.sh
```

### Переход в TestFlight и App Store

Когда появится Apple Developer Program:
1. Открой `UXTrainer.xcodeproj` в Xcode и выбери свой `Development Team` для таргетов `UXTrainer` и `UXTrainerWidget`.
2. Выполни `Product -> Archive` и загрузи сборку в TestFlight / App Store Connect.

</details>

---

## Экосистема Molti и автор

- Telegram Mini App: [`@moltiapp_bot`](https://t.me/moltiapp_bot) ([cybertatar/molti](https://github.com/cybertatar/molti))
- Нативный Android-клиент: [cybertatar/molti-android](https://github.com/cybertatar/molti-android)
- Telegram-канал про сайд-проекты и дизайн: [`@daniiltyncherov`](https://t.me/daniiltyncherov)
- Портфолио: [tyncherov.design](https://tyncherov.design)

Сделал **Даниил Тынчеров**, продуктовый дизайнер из Санкт-Петербурга.
