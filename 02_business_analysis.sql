-- 1. Как менялось количество событий по месяцам?

select 
	extract(month from event_time) as month, 
	count(*) as events_count
from cosmetics_event_clean cec 
group by extract(month from event_time)
order by month;


-- 1.1 Как изменилось количество каждого вида события по месяцам 

select 
	extract(month from event_time) as month, 
	event_type,
	count(*) as events_count
from cosmetics_event_clean cec 
group by extract(month from event_time), event_type
order by month, events_count desc;

-- Выводы: наибольшее количество событий произошло в ноябре. Динамика по типам событий внутри одного месяца сохраняется. 
-- В декабре по сравнению с ноябрем количество событий значительно снижается, при этом спад наблюдается по всем видам событий.


-- 2. Как менялось количество активных пользователей по месяцам?

select 
	extract(month from event_time) as month,
	count(distinct user_id) as active_users
from cosmetics_event_clean
group by extract(month from event_time)
order by month;

-- Количество пользователей снизилось в ноябре, а в декабре незначительно возрасло. 
-- При этом наибольшее количество событий в онлайн-магазине произошло в ноябре. 
-- Это может говорить о росте активности на одного пользователя.

-- 2.1 Среднее кол-во событий на одного пользователя по месяцам

select 
	extract(month from event_time) as month,
	count(*) as events_count,
	count(distinct user_id) as active_users,
	round(count(*) * 1.0 / count(distinct user_id), 2) as events_per_user
from cosmetics_event_clean
group by extract(month from event_time)
order by month;

-- Среднее кол-во событий на одного пользователя возрастает в ноябре по сравнению с октябрем, но в декабре снова снижается.
-- Из этого можно сделать вывод, что рост количества событий на сайте связан не с количеством пользователей, а с ростом кол-ва их действий с сайтом.
-- В декабре активность пользователей стала ниже, чем в октябре и ноябре.

-- 2.2 Динамика событий в ноябре

select 
	date_trunc('day', event_time) as day_of_Nov,
	count(*) as events_count,
	count(distinct user_id) as active_users,
	round(count(*) * 1.0 / count(distinct user_id), 2) as events_per_user
from cosmetics_event_clean
where date_trunc('month', event_time) = '2019-11-01'
group by date_trunc('day', event_time)
order by day_of_Nov;

 -- В ноябре количество событий распределенно неравномерно, наибольшая активность наблюдается в конце месяца. 
 -- В эти дни также возрасло количество пользователей на сайте и, соотевтсвенно, среднее кол-во событий на пользователя. 

 -- Выводы: Наибольшее количество пользователей взаимодействовало с сайтом в октябре, наименьшее - в ноябре. 
 -- При этом ноябрь стал самым активным месяцем для онлайн-магазина. Это можно связать с ростом среднего кол-ва событий на пользователя. 
 -- Анализ по дням месяца показал, что события распределены неравномерно: отдельные дни во второй половине месяца дают заметные всплески событий.
 
 
 -- 3. Новые пользователи по месяцам
 
 with first_event_time as (
 	select user_id,
 		min(event_time) as first_event
 	from cosmetics_event_clean cec
 	group by user_id)
 
select
	date_trunc('month', first_event) as event_month,
	count(*) as new_users_count
from first_event_time
group by date_trunc('month', first_event)
order by event_month;

-- Вывод: приток пользователей за октябрь нельзя считать достоверным, так как это первый месяц в датасете. Однако в ноябре и декабре
-- количество новых пользоватеелй снижается. 
 
 
-- 4.Распределение событий по типам

select event_type,
	count(*) as count_event,
	round(count(*) * 100.0 / (select count(*) from cosmetics_event_clean), 2) as events_per
from cosmetics_event_clean cec 
group by event_type
order by count_event desc;

-- Вывод: основную часть событий составляют просмотры - это практически 49% от всего количества событий. 
-- По мере движения пользователя к покупке сокращается число действий на сайте. 

-- 5. Воронка пользователей и конверсия между этапами

with funnel as(
select 
	count(distinct case when event_type = 'view' then user_id end) as count_view,
	count(distinct case when event_type = 'cart' then user_id end) as count_cart,
	count(distinct case when event_type = 'purchase' and price > 0 then user_id end) as count_purchase
from cosmetics_event_clean cec 
)

select 
	count_view,
	count_cart,
	count_purchase,
	round(count_cart * 100.0 / count_view, 2) as view_to_cart_conversion,
	round(count_purchase * 100.0 / count_cart, 2) as cart_to_purchase_conversion,
	round(count_purchase * 100.0 / count_view, 2) as view_to_purchase_conversion
from funnel;

-- Выводы: по результатам подсчета конверсии можно заметить, что на каждом этапе количество пользователей снижается. 
-- Общая конверсия просмотр-совершение покупки около 7%, что может указывать на возможные барьеры между интересом к товару и завершением покупки.
-- * Воронка построена на уровне пользователей за весь период. Запрос фиксирует наличие событий view, cart и purchase,
-- но не проверяет строгий порядок действий и не связывает события внутри одной сессии, так как большая часть данных о сессиях недоступна.
 
-- 6. Выручка, покупки и средняя стоимость купленного продукта по месяцам
 
 select 
 	date_trunc('month', event_time) as event_month,
 	count(distinct user_id) as users_count,
 	sum(price) as revenue,
 	count(*) purchases_count,
 	round(avg(price), 2) as average_purchase_value
 from cosmetics_event_clean
 where event_type = 'purchase' and price > 0
 group by date_trunc('month', event_time);
 
-- Выводы: в ноябре наблюдается максимальная выручка за анализируемый период. Средняя стоимость покупки в ноябре ниже, чем в октябре и декабре, 
-- поэтому рост выручки связан с ростом количества покупателей и количества покупок.
-- В декабре средняя стоимость покупки стала максимальной за период, однако количество покупателей и покупок снизилось, 
-- поэтому выручка самая низкая за три месяца.


-- 7. Анализ брендов и товаров по выручке

select 
	category_id,
	sum(price) as revenue,
	count(*) as purchases_count
from cosmetics_event_clean
where event_type = 'purchase' and price > 0
group by category_id
order by revenue desc
limit 10;

-- Интерпритация наиболее популярных категорий затруднена, так как в датасете категория для большинства товаров не определена.
-- Однако благодаря группировки по id категорий мы видим, что выручка среди них распределена неравномерно. 
 
 select 
	brand,
	sum(price) as revenue,
	count(*) as purchases_count
from cosmetics_event_clean
where event_type = 'purchase' and price > 0
group by brand
order by revenue desc
limit 10;

-- При анализе популярных брендов бОльшая часть выручки приходится на неизвестные бренды, которые образовали одну группу. 
-- Несмотря на это, топ брендов можно проанализировать. Самыми популярными оказались "runail", "grattol" и "irisk".

  select 
	product_id,
	sum(price) as revenue,
	count(*) as purchases_count
from cosmetics_event_clean
where event_type = 'purchase' and price > 0
group by product_id
order by revenue desc
limit 10;
 
-- По анализу популрных продуктов и, в целом, по анализу категорий и брендов можно заметить, что максимальную выручку приносит 
-- небольшое количество покупок конкретного товара. Из этого сделаем вывод, что по выручке лидируют продукты с высокой средней стоимостью.

select
	brand,
	category_id,
	product_id,
	sum(price) as revenue,
	count(*) as purchases_count
from cosmetics_event_clean
where event_type = 'purchase' and price > 0
group by brand, category_id, product_id
order by revenue desc
limit 10;

-- Далее были рассмотрены товары с наибольшей выручкой внутри брендов и категорий. Блогодаря этому было выявлено 
-- какие бренды и товарные группы формируют выручку. 

-- Выводы: топ товаров по выручке указывает на то, что основной вклад в продажи дают отдельные товары из разных брендов и категорий.
-- При этом высокая выручка товара может быть связана как с большим количеством покупок, так и с высокой средней ценой.
-- Товар топ-1 по выручке имеет относительно небольшое количество покупок, что может указывать на стоимость выше, чем у других товаров.
-- При этом в топ многие товары попадают за счет большого обьема покупок.
-- Определение популярных категорий товаров затруднено, однако по id категорий было определено какие группы товаров важны для бизнеса.


-- 8. Топ-10 пользователей с наибольшей выручкой

 select 
 	user_id,
 	count(*) as purchases_count,
 	round(avg(price), 2)as average_purchase_value,
 	sum(price) as revenue
from cosmetics_event_clean
where event_type = 'purchase' and price > 0
group by user_id
order by revenue desc
limit 10;
 	

 with  top_revenue as(select 
 	user_id,
 	sum(price) as revenue
from cosmetics_event_clean
where event_type = 'purchase' and price > 0
group by user_id
order by revenue desc
limit 10)

select 
	round(sum(revenue) * 100.0 / 
			(select sum(price) 
			from cosmetics_event_clean 
			where event_type = 'purchase' and price > 0), 2
			)
from top_revenue;

-- Выводы: При анализе пользователей по выручке было выявлено, что наибольший вклад в продажи дают пользователи
-- с разными моделями покупательского поведения - некоторые за счет большого количества покупок, 
-- а некоторые из-за покупок более дорогостоящих товаров. При расчете вклада таких пользователей в общую выручку магазина 
-- было выяснено, что их вклад незначителен. Так, продажи распределены между широкой базой покупателей, а не зависят от небольшой группы.
-- Однако, благодаря такому анализу были выявлены пользователи, для которых могут быть актуальны программы лояльности, 
-- персональные предложения или отдельный анализ предпочтений по брендам и товарам.
 	
 	
 
 
 