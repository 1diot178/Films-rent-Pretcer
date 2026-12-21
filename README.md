# Прокат фильмов на дисках

Внутренний веб-интерфейс для сотрудников проката: кассир находит клиента, проверяет свободные диски и оформляет бронь на его имя.

## ДЗ 1. Идея и проектирование БД

### Сотрудник и задача

Кассир-администратор проката. Его задача: найти клиента, проверить, какие экземпляры фильма свободны, и оформить бронь на выбранные диски.

### Рабочий сценарий

1. Клиент называет фильм. Кассир ищет его по части названия.
2. Система показывает экземпляры фильма. Свободным считается диск, у которого нет открытой выдачи (`returned_at IS NULL`).
3. Кассир находит клиента по имени или телефону.
4. Кассир оформляет бронь: создаётся запись в `bookings` и по одной записи в `booking_items` на каждый выбранный диск.
5. Когда клиент возвращает диск, в `booking_items` заполняется `returned_at`, и диск снова считается свободным.

### Правила данных

- Одна бронь может включать несколько экземпляров.
- Один экземпляр может встречаться в разных бронях в разные даты. Эту связь хранит таблица `booking_items`.
- У одного фильма может быть несколько экземпляров. Инвентарный код экземпляра уникален.
- Телефон клиента уникален.
- Срок возврата не может быть раньше даты брони.
- Пока диск не вернули, `returned_at` пустой (NULL). После возврата в нём дата возврата.
- Состояние экземпляра: `new`, `good`, `worn` или `damaged`.
- Что выдаются только свободные диски, контролирует кассир при оформлении брони. Ограничением БД это не закрыто.

### Вопрос для будущего отчёта

Какие выдачи просрочены на выбранную дату и у каких клиентов?

### Таблицы

**movies** — каталог фильмов.

| Поле | Тип | Ключ | Обязательно | Ограничения |
|---|---|---|---|---|
| movie_id | SERIAL | PK | да | |
| title | VARCHAR(150) | | да | |
| release_year | INT | | да | CHECK от 1888 до 2100 |
| genre | VARCHAR(50) | | да | |

**copies** — физические экземпляры дисков.

| Поле | Тип | Ключ | Обязательно | Ограничения |
|---|---|---|---|---|
| copy_id | SERIAL | PK | да | |
| movie_id | INT | FK → movies | да | |
| inventory_code | VARCHAR(20) | | да | UNIQUE |
| condition | VARCHAR(20) | | да | DEFAULT 'good', CHECK из четырёх значений |

**customers** — клиенты проката.

| Поле | Тип | Ключ | Обязательно | Ограничения |
|---|---|---|---|---|
| customer_id | SERIAL | PK | да | |
| full_name | VARCHAR(100) | | да | |
| phone | VARCHAR(20) | | да | UNIQUE |

**employees** — сотрудники проката.

| Поле | Тип | Ключ | Обязательно | Ограничения |
|---|---|---|---|---|
| employee_id | SERIAL | PK | да | |
| full_name | VARCHAR(100) | | да | |
| position | VARCHAR(50) | | да | |

**bookings** — брони. Одна запись на одно оформление.

| Поле | Тип | Ключ | Обязательно | Ограничения |
|---|---|---|---|---|
| booking_id | SERIAL | PK | да | |
| customer_id | INT | FK → customers | да | |
| employee_id | INT | FK → employees | да | |
| booked_at | DATE | | да | DEFAULT CURRENT_DATE |
| due_date | DATE | | да | CHECK due_date >= booked_at |

**booking_items** — позиции брони. Связующая таблица между бронями и экземплярами.

| Поле | Тип | Ключ | Обязательно | Ограничения |
|---|---|---|---|---|
| booking_id | INT | PK, FK → bookings | да | ON DELETE CASCADE |
| copy_id | INT | PK, FK → copies | да | |
| returned_at | DATE | | нет | **NULL допустим**: диск ещё не вернули |

Первичный ключ `booking_items` составной: `(booking_id, copy_id)`. Один диск нельзя добавить в одну бронь дважды.

### Связи

| Связь | Тип | Поля соединения |
|---|---|---|
| movies → copies | 1:N | `copies.movie_id = movies.movie_id` |
| customers → bookings | 1:N | `bookings.customer_id = customers.customer_id` |
| employees → bookings | 1:N | `bookings.employee_id = employees.employee_id` |
| bookings ↔ copies | M:N через `booking_items` | `booking_items.booking_id = bookings.booking_id`, `booking_items.copy_id = copies.copy_id` |

### Дата и время

Для операций используются поля типа DATE: `booked_at` (дата брони), `due_date` (срок возврата) и `returned_at` (дата возврата). Время суток для проката не нужно, срок считается в днях.

### Нормализация

Название, год и жанр фильма вынесены из таблицы экземпляров в отдельную таблицу `movies`. Иначе у каждого диска одного фильма эти данные повторялись бы и могли расходиться. Теперь фильм описан один раз, а `copies` хранит только то, что относится к конкретному диску: инвентарный код и состояние.

## ДЗ 2. Таблицы и данные

### ER-диаграмма

```mermaid
erDiagram
    movies ||--o{ copies : "имеет экземпляры"
    customers ||--o{ bookings : "оформляет"
    employees ||--o{ bookings : "принимает"
    bookings ||--o{ booking_items : "содержит"
    copies ||--o{ booking_items : "входит в"

    movies {
        int movie_id PK
        string title
        int release_year
        string genre
    }
    copies {
        int copy_id PK
        int movie_id FK
        string inventory_code UK
        string condition
    }
    customers {
        int customer_id PK
        string full_name
        string phone UK
    }
    employees {
        int employee_id PK
        string full_name
        string position
    }
    bookings {
        int booking_id PK
        int customer_id FK
        int employee_id FK
        date booked_at
        date due_date
    }
    booking_items {
        int booking_id PK, FK
        int copy_id PK, FK
        date returned_at
    }
```

### Порядок запуска

На пустой базе `film_rental`:

```bash
psql -U postgres -d film_rental -f db/schema.sql
psql -U postgres -d film_rental -f db/seed.sql
```

Оба файла выполняются целиком без ошибок. Те же файлы можно открыть в pgAdmin (Query Tool) и выполнить по F5.

### Состав тестовых данных

В каждой основной и в связующей таблице не менее 20 записей. Особые случаи:

- допустимый NULL: 7 открытых выдач без `returned_at`;
- записи без операций: экземпляры DVD-022, DVD-023 и DVD-024 ни разу не выдавали, клиенты с 19 по 22 ничего не бронировали;
- границы периода: брони от 1 ноября и от 1 декабря 2026;
- разные итоги по сотрудникам: у Ольги Мироновой 9 броней, у Игоря Белова 5, у Светланы Ким 4, у Артура Назарова 2, у Полины Рябовой и Дениса Кузьмина по 1, у остальных нет броней.

### Число строк после seed.sql

```sql
SELECT 'movies' AS t, COUNT(*) FROM movies
UNION ALL SELECT 'copies', COUNT(*) FROM copies
UNION ALL SELECT 'customers', COUNT(*) FROM customers
UNION ALL SELECT 'employees', COUNT(*) FROM employees
UNION ALL SELECT 'bookings', COUNT(*) FROM bookings
UNION ALL SELECT 'booking_items', COUNT(*) FROM booking_items;
```

| Таблица | Строк |
|---|---|
| movies | 22 |
| copies | 24 |
| customers | 22 |
| employees | 20 |
| bookings | 22 |
| booking_items | 25 |

### Проверка ограничений

Команды лежат в `db/checks.sql` и выполняются отдельно от `seed.sql`. Каждую команду запускаю по одной.

| Проверка | Команда | Сработавшее ограничение |
|---|---|---|
| Ссылка на несуществующий экземпляр | `INSERT INTO booking_items (booking_id, copy_id) VALUES (1, 999);` | внешний ключ `booking_items_copy_id_fkey`: экземпляра 999 нет в `copies` |
| Дубль телефона клиента | `INSERT INTO customers (customer_id, full_name, phone) VALUES (100, 'Тест Дубль', '+79001000001');` | UNIQUE `customers_phone_key`: телефон `+79001000001` уже есть |

В обоих случаях PostgreSQL отклоняет запись, число строк в таблицах не меняется.
