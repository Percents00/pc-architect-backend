# PC ARCHITECT — Backend

FastAPI, Python 3.14, PostgreSQL 18. API каталога, проверки совместимости, регистрации, токенов, приватных сборок и админ-панели. Схема БД и начальные данные находятся в этом репозитории.

## Репозитории проекта

- [Фронтенд](https://github.com/Percents00/pc-architect-frontend)
- [Документация](https://github.com/Percents00/pc-architect-docs)

## Подготовка

Разместите репозитории рядом.

```text
PC_ARCHITECT/
  pc-architect-frontend/
  pc-architect-backend/
    compose.yaml
    .env.example
  pc-architect-docs/
```

Для совместного запуска настройте `.env` рядом с [compose.yaml](compose.yaml) и выполните `docker compose up --build -d` из `pc-architect-backend`. Сайт будет доступен на [http://127.0.0.1:8080/](http://127.0.0.1:8080/). Подготовка `.env` описана в [инструкции установки](https://github.com/Percents00/pc-architect-docs/blob/main/database.md#первая-установка). Дальнейшие команды нужны для запуска бэкенда отдельно.

Перед созданием окружения проверьте `python --version`. Команда должна запускать Python 3.14. Если установлено несколько версий, укажите полный путь к нужному `python.exe`.

Запустите PostgreSQL 18. В папке `pc-architect-backend` откройте PowerShell и подготовьте окружение и пустую БД.

```powershell
python --version
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt

$pgBin = 'C:\Program Files\PostgreSQL\18\bin'
$pgPassword = Read-Host 'Пароль PostgreSQL' -AsSecureString
$env:PGPASSWORD = [System.Net.NetworkCredential]::new('', $pgPassword).Password
Remove-Variable pgPassword
& "$pgBin\createdb.exe" -U postgres -h 127.0.0.1 -p 5432 -E UTF8 pc_architect
if ($LASTEXITCODE -ne 0) { throw 'Не удалось создать базу pc_architect' }
foreach ($file in (Get-ChildItem .\sql\*.sql | Sort-Object Name)) {
    & "$pgBin\psql.exe" -X -v ON_ERROR_STOP=1 -U postgres -h 127.0.0.1 -p 5432 -d pc_architect -f $file.FullName
    if ($LASTEXITCODE -ne 0) { throw $file.Name }
}
```

Готовое окружение повторно создавать не нужно. Если база существует, пропустите `createdb` и проверку его результата. SQL-файлы выполняйте только для пустой БД. При другой папке установки PostgreSQL измените `$pgBin`.

Для первого запуска выполните команды из следующего раздела в том же окне PowerShell.

## Следующий запуск

Запустите PostgreSQL. В папке `pc-architect-backend` задайте пароль в новом терминале и запустите FastAPI.

```powershell
if (-not $env:PGPASSWORD) {
    $pgPassword = Read-Host 'Пароль PostgreSQL' -AsSecureString
    $env:PGPASSWORD = [System.Net.NetworkCredential]::new('', $pgPassword).Password
    Remove-Variable pgPassword
}
$env:DATABASE_URL = 'postgresql://postgres@127.0.0.1:5432/pc_architect'
if (-not $env:APP_SECRET_KEY) {
    $env:APP_SECRET_KEY = .\.venv\Scripts\python.exe -c "import secrets; print(secrets.token_hex(32))"
}
.\.venv\Scripts\python.exe -m uvicorn app.main:app
```

Стандартное подключение в этом примере — `127.0.0.1:5432`, пользователь `postgres`, база `pc_architect`. При прямом запуске Uvicorn переменные берутся из текущего окружения. Чтобы сохранять сеансы между запусками, задавайте один и тот же `APP_SECRET_KEY` длиной от 32 байт.

Откройте [проверку БД](http://127.0.0.1:8000/api/health/) или [схему OpenAPI](http://127.0.0.1:8000/api/openapi.json). Интерфейс запускается в другом терминале по [инструкции фронтенда](https://github.com/Percents00/pc-architect-frontend/blob/main/README.md#разработка). Остановка — `Ctrl+C`.

## Данные и проверки

`sql/` содержит схему PostgreSQL, начальный каталог из 8 категорий и 87 моделей с ценами, а также два примера рекламных объявлений. Права администратора выдаются [по email](#админ-панель-и-реклама). При отдельном запуске используйте `.\.venv\Scripts\python.exe -m app.make_admin admin@example.com` с настроенным подключением к БД.

Для проверки API укажите в `TEST_DATABASE_URL` адрес тестовой PostgreSQL. Роль должна иметь право создавать схемы. Тесты создают отдельную схему и удаляют её после проверки.

```powershell
.\.venv\Scripts\python.exe -m pip install httpx
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
```

Не включайте в репозиторий `.venv` и `.env`. Общая документация находится в [pc-architect-docs](https://github.com/Percents00/pc-architect-docs/blob/main/README.md).

## Цены и источники

В `component_prices` хранятся цена в рублях, адрес предложения и дата проверки. В сохранённых сборках отображаются цены текущего каталога. Доставка и сборка в сумму не входят. Часть начальных цен получена по снимкам страниц магазинов. Наличие и итоговую стоимость уточняйте у продавца.

Для сверки предложений [Регарда](https://www.regard.ru/catalog/brand/palit) выполните `docker compose exec backend python -m app.refresh_prices` из `pc-architect-backend`. Команда показывает изменения. Параметр `--apply` записывает цены доступных товаров при точном совпадении адреса предложения. Цены других магазинов можно изменить в админ-панели.

Для проверки по сохранённым страницам поместите свежие HTML-файлы с разметкой JSON-LD в папку `offers`. Датой проверки при записи будет день запуска команды.

```powershell
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
Get-Content -Raw -Encoding UTF8 ./offers/*.html | docker compose exec -T backend python -m app.refresh_prices --stdin
```

Источники характеристик — карточки товаров и справочники [NVIDIA](https://www.nvidia.com/en-us/geforce/graphics-cards/compare/), [Sapphire](https://www.sapphiretech.com/en/consumer/pulse-radeon-rx-9070-xt-16g-gddr6) и [Intel](https://www.intel.com/content/www/us/en/products/sku/134587/intel-core-i512400f-processor-18m-cache-up-to-4-40-ghz/specifications.html).

## Админ-панель и реклама

Для назначения первого администратора зарегистрируйте пользователя на сайте. Выполните команду из папки `pc-architect-backend` и подставьте email его учётной записи.

```powershell
docker compose exec backend python -m app.make_admin admin@example.com
```

Обновите страницу и откройте [«Управление»](http://127.0.0.1:8080/#/admin). Администратор редактирует каталог и цены, блокирует пользователей, просматривает и удаляет сборки, размещает рекламу сторонних сервисов.

В разделе «Пользователи» администратор может выдать те же права другой активной учётной записи. Для этого нажмите «Назначить администратором» рядом с её email и подтвердите действие. Получателю достаточно обновить страницу.

В разделе «Реклама» нажмите «Добавить баннер». Укажите заголовок и HTTPS-ссылку на сайт рекламодателя. Описание и изображение необязательны. Поддерживаются PNG, JPEG и WebP до 2 МБ. Флажок «Показывать на сайте» включает показ в конфигураторе и каталоге.
