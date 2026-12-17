
--1.Метрики продаж и выручки  
--MOM абсолютная разница в деньгах 
select 
date_trunc('month',order_time::date) as month,
sum (total_usd) as revenue,
sum (total_usd)- lag(sum (total_usd)) over (order by date_trunc('month',order_time::date) ) as mom_abs
from  orders 
group by date_trunc('month',order_time::date) 

-- Топ-10 месяцев по выручке 
select  date_trunc('month',order_time::date) as month,
sum (total_usd) as revenue,
dense_rank() over (order by sum (total_usd) desc ) 
 from orders 
 group by date_trunc('month',order_time::date) 
 limit 10
 
 -- AOV  средний чек 
 select
 round(sum(total_usd)::numeric/count(order_id ),2) as AOV
 from orders
 
 
 --ARPPU средняя выручка на покупателя
 select 
 round(sum(total_usd) :: numeric/  count(distinct customer_id) ,2)as ARPPU
 from orders 

 
 --Процент от выручки по городам от общей выручки.
  select 
    country,
    sum(total_usd)as revenue_country,
    round(sum(total_usd)::numeric  * 100/ (select sum(total_usd)::numeric  from orders), 2) as share_revenue
from orders
group by country
order by revenue_country desc; 

--Сравнение количество покупок со скидкой и без 

select 
count (order_id) filter (where discount_pct = 0 )as cnt_order_discount
 from orders
 union all
 select 
 count (order_id) filter (where discount_pct = 0 )*100/count (order_id)
 from orders 
 
 select 
count (order_id) filter (where discount_pct > 0 )as cnt_order_discount
 from orders
 union all
 select 
 count (order_id) filter (where discount_pct > 0 )*100/count (order_id)
 from orders 
 
 
 --2.Клиентские метрики
 
 --Общее количество уникальных покупателей 16268
 select count (distinct customer_id) as cnt_unic_customer
 from orders 
 
 ---Доля успешных клиентов 81
 select 
 count(distinct customer_id)filter (where event_type='purchase')::numeric/(select  count(distinct customer_id)  from customers )*100 as v
 from  customers   
 join sessions  using  (customer_id) 
 join events   using  (session_id)
 
 --Повторные покупки -33580
 select count (* ) as repeat_users
  from orders 
    having count (customer_id )>1
order by  repeat_users desc 
 

--Доля повторных покупок от всех покупателей. 
select 
   (select count(*) from ( select customer_id  from orders  group by customer_id  having count(order_id) > 1 ) as repeat_users)::numeric     
  / (select count(*) from customers)  * 100 as share_repeat_users;
 
 ---RFM-анализ
with agg as (
select customer_id, max(order_time)as last_order,count(order_id) as cnt_order, sum(total_usd)as revenue
from orders
group by customer_id
)
select customer_id,
ntile (3) over (order by '2025.10.31'::date - last_order::date ) as r,
ntile (3) over (order by cnt_order) as f,
ntile (3) over (order by revenue ) as m 
from agg
order by r desc,f desc,m desc

--LTV(когортный)
with first_orders as (
select customer_id, date_trunc('month',min(order_time)::date) as cohort_date
from orders 
group by customer_id),
cohort_size as (
select 
cohort_date, count (distinct customer_id) as chorort_user_cnt 
from first_orders
group by cohort_date),
user_active as (
select customer_id, cohort_date,date_trunc('month',order_time::date) as active_date,total_usd
from orders 
join first_orders  using (customer_id))
SELECT 
    cohort_date,
    active_date,
    COUNT(DISTINCT customer_id) AS active_users,
    SUM(total_usd) AS revenue,
    ROUND(SUM(total_usd)::numeric / COUNT(DISTINCT customer_id), 2) AS ltv
FROM user_active
GROUP BY cohort_date, active_date
ORDER BY cohort_date, active_date;



-- Retention month

with first_order as(
select customer_id, min(order_time):: date as cohort_date
from orders
group by customer_id
),
size_cohort as(
select 
cohort_date, count(distinct customer_id) as cohort_user
from first_order
group by cohort_date
),
life as (
select customer_id,cohort_date, (order_time::date-cohort_date) as day_of_life
from orders
join first_order using(customer_id)) 
select cohort_date,day_of_life, count(distinct customer_id) active_users,
round (count(distinct customer_id)*100.0/cohort_user,2  ) retention_rate
from life
join size_cohort using (cohort_date)
where day_of_life='30'
group by cohort_date,day_of_life,cohort_user

--4. Метрики по устройствам и каналам

--Конверсия и выручка по типам устройств 

select device, count(*) as orders, sum(total_usd) as revenue,
round(count(*) * 100.0 / sum(count(*)) over(), 2) as share_orders_pct
from orders 
group  by device
order by share_orders_pct desc;
--Конверсия и выручка по источникам трафика
select source, count(*) as orders, sum(total_usd) as revenue,
round(count(*) * 100.0 / sum(count(*)) over(), 2) as share_source_pct
from orders 
group by source
order by share_source_pct desc;

-- Сравнение активности и покупок по странам
select country, count(*) as orders, sum(total_usd) as revenue,
round(count(*) * 100.0 / sum(count(*)) over(), 2) as share_country_pct
from orders 
group by country
order by share_country_pct desc;

--5. Товарные метрики 

--Топ категорий по выручке и по марже (прибыли).
select category, round(sum(unit_price_usd*quantity)::numeric,2)as revenue, round(sum(margin_usd*quantity)::numeric,2) as margin
from order_items  
JOIN products USING(product_id)
group by category
order by revenue desc , margin desc 

--Топ товаров по количеству продаж (штук) и по выручке.
select name, sum(quantity) as sold , round(sum(unit_price_usd*quantity)::numeric,2)as revenue
from order_items 
JOIN products USING(product_id)
group by name
order by sold desc, revenue desc 

--Средняя маржинальность категорий.
select category, round(sum(margin_usd*quantity)::numeric / sum(unit_price_usd*quantity)::numeric *100,2) as margin_pct
 from order_items  
JOIN products USING(product_id)
group by category
order by margin_pct desc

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


--Общая конверсия сайта (CR): доля сессий, которые закончились покупкой. -27.98
select round (count(distinct session_id ) filter (where event_type = 'purchase' )*100.0 / count(distinct session_id ),2) as CR_sessions
from sessions
join events using (session_id)

--Средняя глубина сессии: сколько событий в среднем совершает пользователь за один визит. -38
with step1 as (
select customer_id, count (event_id) as esers_event 
from sessions
join events using (session_id)
group by customer_id
)
select round(avg(esers_event),2) as avg_session_depth
from step1 



select min(order_time),
max(order_time)
from orders o 


SELECT COUNT(DISTINCT customer_id) FROM public.orders;

SELECT count(*) FROM public.orders;
SELECT count(*) FROM public.order_items;
SELECT count(*) FROM public.products;