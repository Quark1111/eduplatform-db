SET search_path TO eduplatform, public;

-- Успешность курсов. Для каждого курса рассчитать процент студентов,
-- которые получили сертификат, и средний рейтинг.
-- Вывести название курса, процент завершения и средний рейтинг.
CREATE OR REPLACE VIEW v_course_success AS
SELECT c.name AS course_name,
       COUNT(sc.student_id) AS student_count,
       100.0 * COUNT(cert.id) / NULLIF(COUNT(sc.student_id), 0)
           AS completion_percent,
       AVG(r.rating) AS avg_rating,
       c.id AS course_id
FROM courses AS c
LEFT JOIN student_course AS sc ON sc.course_id = c.id
LEFT JOIN certificates AS cert
  ON cert.student_id = sc.student_id
 AND cert.course_id = sc.course_id
LEFT JOIN reviews AS r
  ON r.student_id = sc.student_id
 AND r.course_id = sc.course_id
GROUP BY c.id, c.name;

SELECT course_name,
       ROUND(completion_percent, 2) AS completion_percent,
       ROUND(avg_rating, 2) AS avg_rating
FROM v_course_success
ORDER BY course_id;

-- 6. Популярность направлений. Определить, какое направление обучения
-- наиболее популярно (по количеству записей) для каждого уровня сложности.
CREATE OR REPLACE VIEW v_popular_specializations AS
WITH popularity AS (
    SELECT c.level,
           s.name AS specialization,
           COUNT(sc.student_id) AS student_count
    FROM courses AS c
    JOIN specializations AS s ON s.id = c.specialization_id
    LEFT JOIN student_course AS sc ON sc.course_id = c.id
    GROUP BY c.level, s.id, s.name
),
ranked AS (
    SELECT level,
           specialization,
           student_count,
           DENSE_RANK() OVER (
               PARTITION BY level
               ORDER BY student_count DESC
           ) AS place
    FROM popularity
)
SELECT level,
       specialization,
       student_count
FROM ranked
WHERE place = 1;

SELECT level, specialization, student_count
FROM v_popular_specializations
ORDER BY level, specialization, student_count;

-- 7. Найти «скрытые жемчужины»: курсы с количеством студентов менее 50,
-- рейтингом выше 4.8 и процентом завершения выше 80%.
CREATE OR REPLACE VIEW v_hidden_gems AS
SELECT course_name,
       student_count,
       ROUND(avg_rating, 2) AS avg_rating,
       ROUND(completion_percent, 2) AS completion_percent,
       course_id
FROM v_course_success
WHERE student_count < 50
  AND avg_rating > 4.8
  AND completion_percent > 80;

SELECT course_name, student_count, avg_rating, completion_percent
FROM v_hidden_gems
ORDER BY course_id;