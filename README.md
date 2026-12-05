# 💤 LazyVim

A starter template for [LazyVim](https://github.com/LazyVim/LazyVim).
Refer to the [documentation](https://lazyvim.github.io/installation) to get started.

## PostgreSQL в Go-строках

В корне проекта создайте `.pgservice` с именем сервиса в одной строке, например `notification` (то же имя, что в `pg notification`). Если файла нет, можно задать резервный сервис командой `:GoSQLService notification` на текущую сессию Neovim. Вызов без аргумента сбрасывает его.

Нужен `psql` в `PATH` Neovim. Он читает параметры подключения через libpq: `~/.pg_service.conf` или `PGSERVICEFILE`, включая настройки клиентских сертификатов. Пароли и параметры подключения в конфиг Neovim не копируются. Проверить конкретный сервис можно командой `psql -Xw 'postgresql:///?service=notification' -c 'select 1'`.

- Tree-sitter подсвечивает строки, начинающиеся с `SELECT`, `INSERT`, `UPDATE`, `DELETE` или `WITH`. Для многострочных запросов и SQL с кавычками лучше использовать Go raw-строки (обратные кавычки).
- Для колонок Blink читает каталог конкретной таблицы PostgreSQL, включая `schema.table` и `database.schema.table`. Имя базы, если указано, должно совпадать с базой выбранного сервиса. Без схемы PostgreSQL разрешает имя по `search_path`; колонки одноимённых таблиц из других схем не подмешиваются. После `FROM ` и `JOIN ` dadbod по-прежнему предлагает таблицы. Ручной вызов — `<C-Space>`. Первое подключение dadbod синхронно; для удалённых сервисов полезно задать `connect_timeout` в профиле libpq.
- `:GoSQLExplain` отправляет запрос под курсором только по команде: один оператор, `EXPLAIN` без `ANALYZE`, транзакция `READ ONLY`. Для рабочих БД предпочтительна отдельная read-only роль. Параметры `$1` и т. п. автоматически не подставляются; запросы с внутренними `;` и Go escape-последовательностями в обычной строке отклоняются.
