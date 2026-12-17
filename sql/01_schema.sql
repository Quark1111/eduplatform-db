SET search_path TO eduplatform, public;

CREATE TYPE course_level AS ENUM ('initial', 'medium', 'advanced');
CREATE TYPE lesson_type AS ENUM ('video', 'text', 'interactive_task');

CREATE TABLE specializations (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description TEXT NOT NULL
);

CREATE TABLE courses (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    level course_level NOT NULL,
    cost INTEGER NOT NULL CHECK (cost >= 0),
    max_students INTEGER NOT NULL CHECK (max_students > 0),
    specialization_id BIGINT NOT NULL REFERENCES specializations(id),
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    CHECK (end_date >= start_date)
);

CREATE TABLE modules (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    course_id BIGINT NOT NULL REFERENCES courses(id)
);

CREATE TABLE lessons (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    type lesson_type NOT NULL,
    module_id BIGINT NOT NULL REFERENCES modules(id)
);

CREATE TABLE users (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE teachers (
    id BIGINT PRIMARY KEY REFERENCES users(id)
);

CREATE TABLE teacher_course (
    teacher_id BIGINT NOT NULL REFERENCES teachers(id),
    course_id BIGINT NOT NULL REFERENCES courses(id),
    PRIMARY KEY (teacher_id, course_id)
);

CREATE TABLE teacher_specialization (
    teacher_id BIGINT NOT NULL REFERENCES teachers(id),
    specialization_id BIGINT NOT NULL REFERENCES specializations(id),
    PRIMARY KEY (teacher_id, specialization_id)
);

CREATE TABLE students (
    id BIGINT PRIMARY KEY REFERENCES users(id)
);

CREATE TABLE student_course (
    student_id BIGINT NOT NULL REFERENCES students(id),
    course_id BIGINT NOT NULL REFERENCES courses(id),
    enrolled_at TIMESTAMP NOT NULL DEFAULT now(),
    finished_at TIMESTAMP,
    PRIMARY KEY (student_id, course_id),
    CHECK (finished_at IS NULL OR finished_at >= enrolled_at)
);

CREATE TABLE student_progress (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    lesson_id BIGINT NOT NULL REFERENCES lessons(id),
    student_id BIGINT NOT NULL REFERENCES students(id),
    grade SMALLINT NOT NULL CHECK (grade BETWEEN 2 AND 5),
    time_spent_minutes INTEGER NOT NULL DEFAULT 0 CHECK (time_spent_minutes >= 0),
    UNIQUE (student_id, lesson_id)
);

CREATE TABLE reviews (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    student_id BIGINT NOT NULL REFERENCES students(id),
    course_id BIGINT NOT NULL REFERENCES courses(id),
    comment TEXT NOT NULL,
    rating SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    UNIQUE (student_id, course_id),
    FOREIGN KEY (student_id, course_id)
        REFERENCES student_course(student_id, course_id)
);

CREATE TABLE subscribtions (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    student_id BIGINT NOT NULL REFERENCES students(id),
    max_course_level_available course_level NOT NULL,
    expires_at TIMESTAMP NOT NULL
);

CREATE TABLE certificates (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    student_id BIGINT NOT NULL REFERENCES students(id),
    course_id BIGINT NOT NULL REFERENCES courses(id),
    issued_at TIMESTAMP NOT NULL DEFAULT now(),
    UNIQUE (student_id, course_id),
    FOREIGN KEY (student_id, course_id)
        REFERENCES student_course(student_id, course_id)
);