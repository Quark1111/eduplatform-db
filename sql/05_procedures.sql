-- 8. Проверка перед записью. Проверить вместимость курса,
-- действующую подписку, дающую доступ, и повторную запись.

CREATE OR REPLACE PROCEDURE check_enrollment(
    p_student_id BIGINT,
    p_course_id BIGINT
)
LANGUAGE plpgsql
SET search_path TO eduplatform, pg_temp
AS $$
DECLARE
    v_max_students INTEGER;
    v_student_count BIGINT;
    v_level course_level;
BEGIN
    SELECT max_students, level
    INTO v_max_students, v_level
    FROM courses
    WHERE id = p_course_id;

    IF NOT FOUND THEN
        RAISE NOTICE 'Курс не найден';
        RETURN;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM students WHERE id = p_student_id) THEN
        RAISE NOTICE 'Студент не найден';
        RETURN;
    END IF;

    SELECT COUNT(*)
    INTO v_student_count
    FROM student_course
    WHERE course_id = p_course_id;

    IF v_student_count >= v_max_students THEN
        RAISE NOTICE 'Нет свободных мест';
        RETURN;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM subscribtions
        WHERE student_id = p_student_id
          AND expires_at > NOW()
          AND max_course_level_available >= v_level
    ) THEN
        RAISE NOTICE 'Подписка уже даёт доступ к курсу';
        RETURN;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM student_course
        WHERE student_id = p_student_id
          AND course_id = p_course_id
    ) THEN
        RAISE NOTICE 'Студент уже записан на курс';
        RETURN;
    END IF;

    RAISE NOTICE 'Можно записаться';
END;
$$;

-- 9. Автоматическое назначение сертификатов. Выдать сертификаты студентам,
-- завершившим все уроки курса с оценкой выше 4.0, и вывести их список.
-- Условие применяется к каждому уроку: MIN(grade) > 4.0.
-- Для SMALLINT с диапазоном 2..5 это означает оценку 5 за каждый урок.
-- Курс без уроков не участвует; повторный вызов не дублирует сертификаты.
CREATE OR REPLACE PROCEDURE issue_certificates()
LANGUAGE plpgsql
SET search_path TO eduplatform, pg_temp
AS $$
DECLARE
    rec RECORD;
BEGIN
    FOR rec IN
        SELECT sc.student_id,
               sc.course_id,
               u.full_name,
               c.name AS course_name
        FROM student_course AS sc
        JOIN users AS u ON u.id = sc.student_id
        JOIN courses AS c ON c.id = sc.course_id
        JOIN modules AS m ON m.course_id = c.id
        JOIN lessons AS l ON l.module_id = m.id
        LEFT JOIN student_progress AS sp
          ON sp.lesson_id = l.id
         AND sp.student_id = sc.student_id
        WHERE NOT EXISTS (
            SELECT 1
            FROM certificates AS cert
            WHERE cert.student_id = sc.student_id
              AND cert.course_id = sc.course_id
        )
        GROUP BY sc.student_id, sc.course_id, u.full_name, c.name
        HAVING COUNT(l.id) = COUNT(sp.lesson_id)
           AND MIN(sp.grade) > 4.0
        ORDER BY sc.student_id, sc.course_id
    LOOP
        INSERT INTO certificates (student_id, course_id)
        VALUES (rec.student_id, rec.course_id)
        ON CONFLICT (student_id, course_id) DO NOTHING;

        IF FOUND THEN
            UPDATE student_course
            SET finished_at = COALESCE(finished_at, NOW())
            WHERE student_id = rec.student_id
              AND course_id = rec.course_id;

            RAISE NOTICE 'Сертификат выдан: %, курс: %',
                rec.full_name, rec.course_name;
        END IF;
    END LOOP;
END;
$$;