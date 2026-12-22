
/* 1.Метрики продаж и выручки 
  MOM: абсолютная разница выручки */
select 
date_trunc('month',order_time::date) as month,
sum (total_usd) as revenue,
sum (total_usd)- lag(sum (total_usd)) over (order by date_trunc('month',order_time::date) ) as mom_abs
from  orders 
group by date_trunc('month',order_time::date) 

/*  Топ-10 месяцев по выручке */ 

select   
      date_trunc('month',order_time::date) as month,
      sum (total_usd) as revenue,
      dense_rank() over (order by sum (total_usd) desc ) AS rank_by_revenue
 from orders 
 group by date_trunc('month',order_time::date) 
 order by revenue desc
 limit 10 ;
 
 /* Средний чек (AOV) */
 
 select
 round(sum(total_usd)::numeric/count(order_id ),2) as AOV
 from orders ;
  
 /*ARPPU: выручка на платящего клиента (за весь период) */
 select 
 round(sum(total_usd) :: numeric/  count(distinct customer_id) ,2)as ARPPU
 from orders 

 
 /* Доля выручки по странам доставки*/
  select 
    country,
    sum(total_usd)as revenue_country,
    round(sum(total_usd)::numeric  * 100/ (select sum(total_usd)::numeric  from orders), 2) as share_revenue
from orders
group by country
order by revenue_country desc; 

/* Доля заказов со скидкой и без*/

 SELECT
    COUNT(order_id) FILTER (WHERE discount_pct = 0) AS orders_without_discount_cnt,
    ROUND(COUNT(order_id) FILTER (WHERE discount_pct = 0) * 100.0 / COUNT(order_id), 2) AS orders_without_discount_pct,
    COUNT(order_id) FILTER (WHERE discount_pct > 0) AS orders_with_discount_cnt,
    ROUND(COUNT(order_id) FILTER (WHERE discount_pct > 0) * 100.0 / COUNT(order_id), 2) AS orders_with_discount_pct
FROM orders;
 
 
 /*2.Клиентские метрики*/
 
 /*Количество уникальных покупателей */ 
 select 
 count (distinct customer_id) as cnt_unique_buyers
 from orders; 
 
 /*Доля клиентов с покупкой - */
 select 
 count(distinct customer_id)filter (where event_type='purchase')::numeric/(select  count(distinct customer_id)  from customers )*100 as v
 from  customers   
 join sessions  using  (customer_id) 
 join events   using  (session_id)
 
 /*Количество клиентов с повторными покупками (с более чем одним заказом)*/
 WITH order_counts AS (
    SELECT 
        customer_id,
        COUNT(order_id) AS orders_cnt
    FROM orders
    GROUP BY customer_id
)
SELECT 
    COUNT(*) AS repeat_customers
FROM order_counts
WHERE orders_cnt > 1;
 
/*Доля повторных покупателей от всех покупателей*/
select 
   (select count(*) from ( select customer_id  from orders  group by customer_id  having count(order_id) > 1 ) as repeat_users)::numeric     
  / (select count(*) from customers)  * 100 as share_repeat_users;
 
 /*RFM-анализ 
 R:3 — самые свежие клиенты, 1 — самые давние */
 
with agg as (
    select customer_id,
           max(order_time) as last_order,
           count(order_id) as cnt_order,
           sum(total_usd) as revenue
    from orders
    group by customer_id
)
select customer_id,
       ntile(3) over (
           order by (select max(order_time)::date from orders) - last_order::date DESC
       ) as r,
       ntile(3) over (order by cnt_order) as f,
       ntile(3) over (order by revenue) as m
from agg
order by r desc, f desc, m desc;

/*LTV( по месяцам )*/

with first_orders as (
    select customer_id,
           date_trunc('month', min(order_time)::date) as cohort_date
    from orders
    group by customer_id
),
cohort_size as (
    select cohort_date,
           count(distinct customer_id) as cohort_user_cnt
    from first_orders
    group by cohort_date
),
revenue as (
    select f.cohort_date,
           sum(o.total_usd) as total_revenue
    from orders o
    join first_orders f using (customer_id)
    group by f.cohort_date
)
select s.cohort_date,
       s.cohort_user_cnt,
       r.total_revenue,
       round(r.total_revenue::numeric / s.cohort_user_cnt, 2) as ltv
from cohort_size s
join revenue r using (cohort_date)
order by s.cohort_date;

/* D7 Retention (строгий): доля клиентов когорты, совершивших покупку ровно на 7-й день после первой */
with first_order as (
    select customer_id,
           date_trunc('month', min(order_time)::date) as cohort_month
    from orders
    group by customer_id
),
size_cohort as (
    select cohort_month,
           count(distinct customer_id) as cohort_user
    from first_order
    group by cohort_month
),
life as (
    select o.customer_id,
           f.cohort_month,
           (o.order_time::date - f.cohort_month::date) as day_of_life
    from orders o
    join first_order f using (customer_id)
),
d7 as (
    select cohort_month,
           count(distinct case when day_of_life = 7 then customer_id end) as active_d7
    from life
    group by cohort_month
)
select s.cohort_month,
       s.cohort_user,
       coalesce(d.active_d7, 0) as active_d7,
       round(coalesce(d.active_d7, 0) * 100.0 / s.cohort_user, 2) as d7_retention
from size_cohort s
left join d7 d using (cohort_month)
order by s.cohort_month;

/* 4. Метрики по устройствам и каналам
Доля заказов и выручки по устройствам  */

select device, count(*) as orders_cnt, sum(total_usd) as revenue,
round(count(*) * 100.0 / sum(count(*)) over(), 2) as share_orders_pct
from orders 
group  by device
order by share_orders_pct desc;

/*Доля заказов и выручки по источникам трафика*/

select source, count(*) as orders, sum(total_usd) as revenue,
round(count(*) * 100.0 / sum(count(*)) over(), 2) as share_source_pct
from orders 
group by source
order by share_source_pct desc;

/*Доля заказов и выручки по странам доставки*/
select country, count(*) as orders, sum(total_usd) as revenue,
round(count(*) * 100.0 / sum(count(*)) over(), 2) as share_country_pct
from orders 
group by country
order by share_country_pct desc;

/* 5. Товарные метрики 
Выручка и маржа по категориям */
select 
    category,
    round(sum(unit_price_usd  * quantity * (1 - discount_pct / 100.0))::numeric, 2) as revenue,
    round(sum(unit_price_usd  * quantity * (1 - discount_pct / 100.0)
        - cost_usd * quantity) ::numeric, 2) as margin
from order_items 
JOIN orders USING (order_id)
JOIN products  USING (product_id)
group by category
order by revenue desc, margin desc;

/*Топ товаров по количеству продаж (штук) и по выручке*/

select 
        name,
    sum(quantity) as sold,
    round(sum(unit_price_usd * quantity * (1 - discount_pct / 100.0))::numeric, 2) as revenue
from order_items 
join orders  using (order_id)
join products  using (product_id)
group by product_id, name
order by sold desc, revenue desc;

--6.Метрики трафика и воронки 

 --Конверсия на каждом шаге воронки:

WITH user_events AS (
    SELECT 
        s.customer_id,
        MIN(e.timestamp) FILTER (WHERE e.event_type = 'page_view')   AS t_view,
        MIN(e.timestamp) FILTER (WHERE e.event_type = 'add_to_cart') AS t_cart,
        MIN(e.timestamp) FILTER (WHERE e.event_type = 'checkout')    AS t_checkout,
        MIN(e.timestamp) FILTER (WHERE e.event_type = 'purchase')    AS t_purchase
    FROM sessions s
    JOIN events e ON s.session_id = e.session_id
    WHERE s.customer_id IS NOT NULL 
    GROUP BY s.customer_id
),
funnel AS (
    SELECT 
        customer_id,
        CASE WHEN t_view IS NOT NULL THEN 1 ELSE 0 END AS step_1,
        CASE WHEN t_view IS NOT NULL AND t_cart > t_view THEN 1 ELSE 0 END AS step_2,
        CASE WHEN t_view IS NOT NULL AND t_cart > t_view AND t_checkout > t_cart THEN 1 ELSE 0 END AS step_3,
        CASE WHEN t_view IS NOT NULL AND t_cart > t_view AND t_checkout > t_cart AND t_purchase > t_checkout THEN 1 ELSE 0 END AS step_4
    FROM user_events
)
SELECT 
    SUM(step_1) AS cnt_view,
    SUM(step_2) AS cnt_cart,
    SUM(step_3) AS cnt_checkout,
    SUM(step_4) AS cnt_purchase,
    ROUND(SUM(step_2) * 100.0 / NULLIF(SUM(step_1), 0), 2) AS cr_view_to_cart,
    ROUND(SUM(step_3) * 100.0 / NULLIF(SUM(step_1), 0), 2) AS cr_view_to_checkout,
    ROUND(SUM(step_4) * 100.0 / NULLIF(SUM(step_1), 0), 2) AS cr_view_to_purchase
FROM funnel;

/*Общая конверсия сайта (CR): доля сессий, которые закончились покупкой */
select round(
    count(distinct s.session_id) filter (where e.event_type = 'purchase') * 100.0
    / count(distinct e.session_id), 2
) as cr_sessions
from sessions s
left join events e using (session_id);

/* Средняя глубина сессии: среднее число событий на одну сессию  */
with step1 as (
    select session_id,
           count(event_id) as events_session
    from sessions 
    left join events  using (session_id)
    group by session_id
)
select round(avg(events_session), 2) as avg_events_session
from step1;
