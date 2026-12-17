В этом проекте я анализирую данные интернет-магазина.
- Инструменты: PostgreSQL, DBeaver, Yandex DataLens.
- Задачи: расчет KPI, построение воронки, анализ поведения клиентов.
  Этапы
  Диаграмма базы данных 
<img width="1421" height="767" alt="Снимок экрана 2026-11-11 122243" src="https://github.com/user-attachments/assets/2b63ce63-9034-4db1-97a0-cda341af72a4" />

описание данных 
Схема базы данных: E-commerce Transactions + Clickstream
1. customers (Клиенты)
customer_id (INT) — Уникальный ID клиента (PK).
name (VARCHAR) — Имя.
email (VARCHAR) — Почта.
country (VARCHAR) — Страна.
age (INT) — Возраст.
signup_date (DATE) — Дата регистрации.
marketing_opt_in (BOOLEAN) — Согласие на рассылку.
2. sessions (Сессии)
session_id (INT) — Уникальный ID визита (PK).
customer_id (INT) — Связь с клиентом (FK). Может быть NULL.
start_time (TIMESTAMP) — Время начала сессии.
device (VARCHAR) — Устройство (mobile, desktop).
source (VARCHAR) — Источник трафика (organic, paid).
country (VARCHAR) — Страна визита.
3. events (События) — Основa воронки
event_id (INT) — Уникальный ID события (PK).
session_id (INT) — Связь с сессией (FK).
timestamp (TIMESTAMP) — Точное время действия.
event_type (VARCHAR) — Тип действия (page_view, add_to_cart, checkout, purchase).
product_id (INT) — Связь с товаром (FK).
qty (INT) — Количество товара.
cart_size (INT) — Размер корзины.
payment (VARCHAR) — Способ оплаты.
discount_pct (NUMERIC) — Процент скидки.
amount_usd (NUMERIC) — Сумма события.
4. orders (Заказы)
order_id (INT) — Уникальный ID заказа (PK).
customer_id (INT) — Кто купил (FK).
order_time (TIMESTAMP) — Время оформления.
payment_method (VARCHAR) — Метод оплаты.
discount_pct (NUMERIC) — Скидка на заказ.
subtotal_usd (NUMERIC) — Сумма без учета скидки.
total_usd (NUMERIC) — Итоговая сумма.
country (VARCHAR) — Страна доставки.
device (VARCHAR) — Устройство.
source (VARCHAR) — Источник трафика.
5. order_items (Состав заказа)
order_id (INT) — Связь с заказом (FK).
product_id (INT) — Связь с товаром (FK).
unit_price_usd (NUMERIC) — Цена за 1 шт.
quantity (INT) — Количество.
line_total_usd (NUMERIC) — Итоговая сумма по строке.
6. products (Товары)
product_id (INT) — Уникальный ID товара (PK).
category (VARCHAR) — Категория.
name (VARCHAR) — Название товара.
price_usd (NUMERIC) — Цена продажи.
cost_usd (NUMERIC) — Себестоимость.
margin_usd (NUMERIC) — Маржа.
7. reviews (Отзывы)
review_id (INT) — Уникальный ID отзыва (PK).
order_id (INT) — Связь с заказом (FK).
product_id (INT) — На какой товар отзыв (FK).
rating (INT) — Оценка.
review_text (VARCHAR) — Текст отзыва.
review_time (TIMESTAMP) — Время написания.
---
Важные связи (для JOIN)
customers.customer_id = sessions.customer_id
sessions.session_id = events.session_id
customers.customer_id = orders.customer_id
orders.order_id = order_items.order_id
products.product_id = order_items.product_id
orders.order_id = reviews.order_id
