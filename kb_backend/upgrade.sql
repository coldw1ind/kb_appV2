-- Add missing tables to an existing installation with users.
CREATE TABLE IF NOT EXISTS learning_sections(id serial PRIMARY KEY,title text NOT NULL,role text NOT NULL);
CREATE TABLE IF NOT EXISTS tests(id serial PRIMARY KEY,section_id integer REFERENCES learning_sections(id),title text NOT NULL,role text,is_attestation boolean DEFAULT false);
CREATE TABLE IF NOT EXISTS test_questions(id serial PRIMARY KEY,test_id integer REFERENCES tests(id) ON DELETE CASCADE,question text NOT NULL,options text NOT NULL,correct_index integer NOT NULL);
CREATE TABLE IF NOT EXISTS schedule_periods(id serial PRIMARY KEY,title text,start_date date NOT NULL,end_date date NOT NULL,status text,published_at timestamp);
CREATE TABLE IF NOT EXISTS shift_wishes(id serial PRIMARY KEY,period_id integer REFERENCES schedule_periods(id),user_id integer REFERENCES users(id),wish_date date,wish_type text,comment text,start_time time,end_time time,UNIQUE(period_id,user_id,wish_date));
CREATE TABLE IF NOT EXISTS draft_shifts(id serial PRIMARY KEY,period_id integer REFERENCES schedule_periods(id),user_id integer REFERENCES users(id),shift_date date,start_time time,end_time time,role text);
CREATE TABLE IF NOT EXISTS shifts(id serial PRIMARY KEY,user_id integer REFERENCES users(id),shift_date date,start_time time,end_time time,role text);
CREATE TABLE IF NOT EXISTS achievements(id serial PRIMARY KEY,user_id integer REFERENCES users(id),type text,value numeric,created_at timestamp DEFAULT now());
CREATE TABLE IF NOT EXISTS courses(id serial PRIMARY KEY,title text,category text,lessons_total integer,sort_order integer);
CREATE TABLE IF NOT EXISTS course_progress(user_id integer REFERENCES users(id),course_id integer REFERENCES courses(id),lessons_done integer,PRIMARY KEY(user_id,course_id));
