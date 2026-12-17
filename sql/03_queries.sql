SET search_path TO eduplatform, public;

-- 1. Найти курсы, которые ведут преподаватели с рейтингом выше 4.5
-- и которые имеют более 100 студентов. Вывести название курса,
-- преподавателя и количество студентов.
WITH rating_teacher AS (
    SELECT tc.teacher_id,
           AVG(r.rating) AS avg_rating
    FROM teacher_course AS tc
    JOIN reviews AS r ON r.course_id = tc.course_id
    GROUP BY tc.teacher_id
),
count_students AS (
    SELECT sc.course_id,
           COUNT(*) AS student_count
    FROM student_course AS sc
    GROUP BY sc.course_id
)
SELECT c.name AS course_name,
       u.full_name AS teacher_name,
       cs.student_count
FROM courses AS c
JOIN teacher_course AS tc ON tc.course_id = c.id
JOIN rating_teacher AS rt ON rt.teacher_id = tc.teacher_id
JOIN count_students AS cs ON cs.course_id = c.id
JOIN users AS u ON u.id = tc.teacher_id
WHERE rt.avg_rating > 4.5
  AND cs.student_count > 100
ORDER BY c.id, tc.teacher_id;


-- 2. Найти студентов, которые завершили более 3 курсов за последний год.
-- Вывести имя студента и количество завершённых курсов.
SELECT u.full_name,
       COUNT(sc.course_id) AS completed_courses
FROM students AS s
JOIN users AS u ON u.id = s.id
JOIN student_course AS sc ON sc.student_id = s.id
WHERE sc.finished_at >= NOW() - INTERVAL '1 year'
  AND sc.finished_at <= NOW()
GROUP BY u.id, u.full_name
HAVING COUNT(sc.course_id) > 3
ORDER BY completed_courses DESC, u.id;

-- 3. Найти модули с наименьшим процентом завершения
-- (студенты начинают, но не заканчивают).
-- Вывести название модуля, курса и процент завершения.
WITH count_lessons AS (
    SELECT l.module_id,
           COUNT(*) AS total_lessons
    FROM lessons AS l
    GROUP BY l.module_id
),
student_modules AS (
    SELECT l.module_id,
           sp.student_id,
           COUNT(*) AS completed_lessons
    FROM student_progress AS sp
    JOIN lessons AS l ON l.id = sp.lesson_id
    JOIN modules AS m ON m.id = l.module_id
    JOIN student_course AS sc
      ON sc.student_id = sp.student_id
     AND sc.course_id = m.course_id
    GROUP BY l.module_id, sp.student_id
),
completed_modules AS (
    SELECT sm.module_id,
           sm.student_id
    FROM student_modules AS sm
    JOIN count_lessons AS cl ON cl.module_id = sm.module_id
    WHERE sm.completed_lessons = cl.total_lessons
),
module_result AS (
    SELECT m.id AS module_id,
           m.name AS module_name,
           c.id AS course_id,
           c.name AS course_name,
           100.0 * COUNT(cm.student_id) / COUNT(sm.student_id)
               AS completion_percent
    FROM student_modules AS sm
    JOIN modules AS m ON m.id = sm.module_id
    JOIN courses AS c ON c.id = m.course_id
    LEFT JOIN completed_modules AS cm
      ON cm.module_id = sm.module_id
     AND cm.student_id = sm.student_id
    GROUP BY m.id, m.name, c.id, c.name
)
SELECT mr.module_name,
       mr.course_name,
       ROUND(mr.completion_percent, 2) AS completion_percent
FROM module_result AS mr
WHERE mr.completion_percent = (
    SELECT MIN(mr2.completion_percent)
    FROM module_result AS mr2
)
ORDER BY mr.course_id, mr.module_id;

-- 4. Найти преподавателей, которые не ведут ни одного активного курса
-- в текущем месяце. Вывести имя преподавателя и специализацию.
SELECT u.full_name,
       s.name AS specialization
FROM teachers AS t
JOIN users AS u ON u.id = t.id
LEFT JOIN teacher_specialization AS ts ON ts.teacher_id = t.id
LEFT JOIN specializations AS s ON s.id = ts.specialization_id
WHERE NOT EXISTS (
    SELECT 1
    FROM teacher_course AS tc
    JOIN courses AS c ON c.id = tc.course_id
    WHERE tc.teacher_id = t.id
      AND c.start_date < DATE_TRUNC('month', CURRENT_DATE) + INTERVAL '1 month'
      AND c.end_date >= DATE_TRUNC('month', CURRENT_DATE)
)
ORDER BY t.id, s.id;