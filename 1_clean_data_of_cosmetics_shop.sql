# Подготовка данных к анализу: проверка и очистка

# Проверка пустых значений и их замена
select 
	count(*) filter (where event_time is null) as event_time_null,
	count(*) filter (where event_type is null or trim(event_type) = '') as event_type_null,
	count(*) filter (where product_id is null) as product_id_null,
	count(*) filter (where category_id is null) as category_id_null,
	count(*) filter (where category_code is null or trim(category_code) = '') as category_code_null,
	count(*) filter (where brand is null or trim(brand) = '') as brand_null,
	count(*) filter (where price is null) as price_null,
	count(*) filter (where user_id is null) as user_id_null,
	count(*) filter (where user_session is null or trim(user_session) = '') as user_session_null
from cosmetics_event;


update cosmetics_event ce 
set category_code = 'unknown'
where trim(category_code) = '';

select 
	count(*) filter (where trim(category_code) = '')
from cosmetics_event;


update cosmetics_event ce 
set brand = 'unknown'
where trim(brand) = '';

select 
	count(*) filter (where trim(brand) = '')
from cosmetics_event;


 # Проверка количсетва событий относительно их типа
select event_type, count(*) as event_count
from cosmetics_event ce 
group by ce.event_type 
order by event_count desc;


# Проверка корректности данных по цене
select 	
	min(price),
	max(price)
from cosmetics_event ce;


select  event_type, count(event_type)
from cosmetics_event ce 
where price <= 0
group by event_type;


# Сверка типов данных с самими данными
select column_name, data_type, udt_name
from information_schema."columns"
where table_name = 'cosmetics_event';


# Проверка корректности даты, количества событий по дням и по месяцам
select min(event_time), max(event_time)
from cosmetics_event ce;


SELECT
    DATE(event_time) AS event_date,
    COUNT(*) AS events_count
FROM cosmetics_event
GROUP BY DATE(event_time)
ORDER BY event_date;


select 
	EXTRACT(month from event_time) as month,
	count(*) as count_event
from cosmetics_event ce 
group by EXTRACT(month from event_time);


# Выявление размеров таблицы
select
	count(*) as rows_count,
	count(distinct event_type) as event_count,
	count(distinct product_id) as products_count,
	count(distinct category_id) as categories_count,
	count(distinct brand) as brand_count,
	count(distinct user_id) as users_count,
	count(distinct user_session) as sessins_count
from cosmetics_event ce ;


# Проверка значимости количества пустых значений
select 
	count(*),
	round(count(*) filter (where category_code = 'unknown') * 100 / count(*), 2) as unknown_category_code_per,
	round(count(*) filter (where brand = 'unknown') * 100 / count(*), 2) as unknown_brand_per,
	count(*) filter (where trim(user_session) = '') as missing_user_session,
	round(count(*) filter (where trim(user_session) = '') * 100.0 / count(*),2) as missing_user_session_per
from cosmetics_event;


# Проверка дубликатов: просмотр примеров и подсчет количества групп дубликатов 
SELECT
    event_time,
    event_type,
    product_id,
    category_id,
    category_code,
    brand,
    price,
    user_id,
    user_session,
    COUNT(*) AS rows_count
FROM cosmetics_event
GROUP BY
    event_time,
    event_type,
    product_id,
    category_id,
    category_code,
    brand,
    price,
    user_id,
    user_session
HAVING COUNT(*) > 1
ORDER BY rows_count DESC
LIMIT 20;


SELECT
    COUNT(*) AS duplicate_groups_count
FROM (
    SELECT
        event_time,
        event_type,
        product_id,
        category_id,
        category_code,
        brand,
        price,
        user_id,
        user_session,
        COUNT(*) AS rows_count
    FROM cosmetics_event
    GROUP BY
        event_time,
        event_type,
        product_id,
        category_id,
        category_code,
        brand,
        price,
        user_id,
        user_session
    HAVING COUNT(*) > 1
) AS duplicates;


 # Количество дубликатов оказалось значительным, поэтому было принято решение создать очищенную таблицу без дублей
create table cosmetics_event_clean as
select distinct *
from cosmetics_event;

# Проверка корректности переноса данных в новую таблицу
select count(*)
from cosmetics_event_clean;


SELECT
    COUNT(*) AS duplicate_groups_count
FROM (
    SELECT
        event_time,
        event_type,
        product_id,
        category_id,
        category_code,
        brand,
        price,
        user_id,
        user_session,
        COUNT(*) AS rows_count
    FROM cosmetics_event_clean
    GROUP BY
        event_time,
        event_type,
        product_id,
        category_id,
        category_code,
        brand,
        price,
        user_id,
        user_session
    HAVING COUNT(*) > 1
) AS duplicates;


select 
	EXTRACT(month from event_time) as month,
	count(*) as count_event
from cosmetics_event_clean
group by EXTRACT(month from event_time);