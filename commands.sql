-- Cristobal Tion DS3A
-- PART 1: DATABASE SCHEMA (3NF)

-- USERS TABLE
CREATE TABLE users (
    user_id      SERIAL PRIMARY KEY,
    name         VARCHAR(100) NOT NULL,
    username     VARCHAR(50) UNIQUE NOT NULL,
    email        VARCHAR(255) UNIQUE NOT NULL,
    password     TEXT NOT NULL,
    bio          TEXT,
    created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- POSTS TABLE
-- Para sa mga post nga gibuhat sa mga user.
CREATE TABLE posts (
    post_id      SERIAL PRIMARY KEY,
    user_id      INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    content      TEXT NOT NULL,
    created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- COMMENTS TABLE
-- Para sa mga comment sa ubang post.
CREATE TABLE comments (
    comment_id   SERIAL PRIMARY KEY,
    post_id      INT NOT NULL REFERENCES posts(post_id) ON DELETE CASCADE,
    user_id      INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    content      TEXT NOT NULL,
    created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- LIKES TABLE
-- Para sa mga “like” nga gibuhat sa user sa usa ka post.
CREATE TABLE likes (
    like_id      SERIAL PRIMARY KEY,
    post_id      INT NOT NULL REFERENCES posts(post_id) ON DELETE CASCADE,
    user_id      INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (post_id, user_id)
);

-- FOLLOWERS TABLE
-- Para sa mga nagsunod (followers ug following) sa usa ka user.
CREATE TABLE followers (
    follower_id      SERIAL PRIMARY KEY,
    follower_user_id INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    followed_user_id INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    followed_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (follower_user_id, followed_user_id)
);

-- MESSAGES TABLE
-- Para sa private message (chat) sa mga user.
CREATE TABLE messages (
    message_id   SERIAL PRIMARY KEY,
    sender_id    INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    receiver_id  INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    content      TEXT NOT NULL,
    sent_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- HASHTAGS TABLE
--  Para sa mga hashtag nga gigamit sa mga post.
CREATE TABLE hashtags (
    hashtag_id   SERIAL PRIMARY KEY,
    tag          VARCHAR(100) UNIQUE NOT NULL
);

-- POST_HASHTAGS TABLE
--  Para i-connect ang post ug hashtag (many-to-many relationship).
CREATE TABLE post_hashtags (
    post_id      INT NOT NULL REFERENCES posts(post_id) ON DELETE CASCADE,
    hashtag_id   INT NOT NULL REFERENCES hashtags(hashtag_id) ON DELETE CASCADE,
    PRIMARY KEY (post_id, hashtag_id)
);

-- PART 2: STORED PROCEDURES (CRUD)

-- 1. CREATE USER
CREATE OR REPLACE PROCEDURE create_user(
    _name VARCHAR(100),
    _username VARCHAR(50),
    _email VARCHAR(255),
    _password TEXT,
    _bio TEXT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO users (name, username, email, password, bio)
    VALUES (_name, _username, _email, _password, _bio);
END;
$$;

-- 2. UPDATE USER BIO
CREATE OR REPLACE PROCEDURE update_user_bio(
    _user_id INT,
    _bio TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE users
    SET bio = _bio
    WHERE user_id = _user_id;
END;
$$;

-- 3. DELETE USER
CREATE OR REPLACE PROCEDURE delete_user(_user_id INT)
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM users WHERE user_id = _user_id;
END;
$$;

-- 4. CREATE POST
CREATE OR REPLACE PROCEDURE create_post(
    _user_id INT,
    _content TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO posts (user_id, content)
    VALUES (_user_id, _content);
END;
$$;

-- 5. UPDATE POST
CREATE OR REPLACE PROCEDURE update_post(
    _post_id INT,
    _content TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE posts
    SET content = _content
    WHERE post_id = _post_id;
END;
$$;

-- 6. DELETE POST
CREATE OR REPLACE PROCEDURE delete_post(_post_id INT)
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM posts WHERE post_id = _post_id;
END;
$$;

-- 7. ADD COMMENT
CREATE OR REPLACE PROCEDURE add_comment(
    _post_id INT,
    _user_id INT,
    _content TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO comments (post_id, user_id, content)
    VALUES (_post_id, _user_id, _content);
END;
$$;

-- 8. LIKE POST
CREATE OR REPLACE PROCEDURE like_post(
    _user_id INT,
    _post_id INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO likes (user_id, post_id)
    VALUES (_user_id, _post_id)
    ON CONFLICT (post_id, user_id) DO NOTHING;
END;
$$;

-- 9. UNLIKE POST
CREATE OR REPLACE PROCEDURE unlike_post(
    _user_id INT,
    _post_id INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM likes
    WHERE user_id = _user_id AND post_id = _post_id;
END;
$$;

-- 10. FOLLOW USER
CREATE OR REPLACE PROCEDURE follow_user(
    _follower_id INT,
    _followed_id INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF _follower_id <> _followed_id THEN
        INSERT INTO followers (follower_user_id, followed_user_id)
        VALUES (_follower_id, _followed_id)
        ON CONFLICT DO NOTHING;
    END IF;
END;
$$;

-- 11. UNFOLLOW USER
CREATE OR REPLACE PROCEDURE unfollow_user(
    _follower_id INT,
    _followed_id INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM followers
    WHERE follower_user_id = _follower_id
      AND followed_user_id = _followed_id;
END;
$$;

-- 12. SEND MESSAGE
CREATE OR REPLACE PROCEDURE send_message(
    _sender_id INT,
    _receiver_id INT,
    _content TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO messages (sender_id, receiver_id, content)
    VALUES (_sender_id, _receiver_id, _content);
END;
$$;

-- 13. ADD HASHTAG TO POST
CREATE OR REPLACE PROCEDURE add_hashtag_to_post(
    _post_id INT,
    _tag VARCHAR(100)
)
LANGUAGE plpgsql
AS $$
DECLARE
    _hashtag_id INT;
BEGIN
    INSERT INTO hashtags (tag)
    VALUES (LOWER(_tag))
    ON CONFLICT (tag) DO NOTHING;

    SELECT hashtag_id INTO _hashtag_id FROM hashtags WHERE tag = LOWER(_tag);

    INSERT INTO post_hashtags (post_id, hashtag_id)
    VALUES (_post_id, _hashtag_id)
    ON CONFLICT DO NOTHING;
END;
$$;

-- PART 3: SAMPLE DATA (DRAGON BALL)

-- Mga user (mga karakter sa Dragon Ball)
CALL create_user('Son Goku', 'goku', 'goku@dragonball.com', 'kamehameha123', 'Training to be the strongest Saiyan!');
CALL create_user('Vegeta', 'vegeta', 'vegeta@dragonball.com', 'princeofall123', 'Pride of the Saiyan race.');
CALL create_user('Bulma Briefs', 'bulma', 'bulma@capsulecorp.com', 'techgenius456', 'Inventor and CEO of Capsule Corp.');
CALL create_user('Piccolo', 'piccolo', 'piccolo@kami.com', 'namekian789', 'Meditating and mentoring Gohan.');
CALL create_user('Krillin', 'krillin', 'krillin@kamehouse.com', 'destructodisc321', 'Strongest human (I think?).');
CALL create_user('Gohan', 'gohan', 'gohan@dragonball.com', 'studious123', 'Balancing studies and saving the world.');

-- Mga post
CALL create_post(1, 'Just finished training with Whis! Feeling powerful! #UltraInstinct');
CALL create_post(2, 'Kakarot, you may have surpassed me... for now.');
CALL create_post(3, 'Working on a new Dragon Radar upgrade!');
CALL create_post(4, 'Peaceful meditation at Kami’s Lookout.');
CALL create_post(5, 'Family day with Android 18 and Marron 💕');
CALL create_post(6, 'Studying hard while dad trains again...');

-- Mga comment
CALL add_comment(1, 2, 'Hmph. Don’t get cocky, Kakarot.');
CALL add_comment(2, 1, 'Thanks Vegeta! Let’s spar soon!');
CALL add_comment(3, 4, 'Technology still amazes me.');
CALL add_comment(4, 3, 'Maybe I’ll build you something for training, Piccolo!');
CALL add_comment(5, 6, 'Glad to see you relaxing, Krillin!');

-- Mga like
CALL like_post(1, 2);
CALL like_post(2, 1);
CALL like_post(3, 4);
CALL like_post(4, 5);
CALL like_post(5, 6);
CALL like_post(6, 1);

-- Mga follow
CALL follow_user(1, 2);
CALL follow_user(2, 1);
CALL follow_user(3, 1);
CALL follow_user(4, 6);
CALL follow_user(6, 1);

-- Mga message
CALL send_message(1, 2, 'Vegeta, let’s train together tomorrow!');
CALL send_message(2, 1, 'Fine, but don’t slow me down, Kakarot.');
CALL send_message(3, 4, 'Piccolo, check out this new scouter prototype!');
CALL send_message(4, 3, 'Interesting. I’ll test it soon.');

-- Mga hashtag
CALL add_hashtag_to_post(1, 'UltraInstinct');
CALL add_hashtag_to_post(2, 'SaiyanPride');
CALL add_hashtag_to_post(3, 'TechGenius');
CALL add_hashtag_to_post(5, 'Family');
CALL add_hashtag_to_post(6, 'StudyHard');

-- Example pag-update sa bio
CALL update_user_bio(2, 'Forever striving to surpass Kakarot.');


-- PART 4: PAG-VERIFY SA MGA RESULTA

SELECT * FROM users;
SELECT * FROM posts;
SELECT * FROM comments;
SELECT * FROM likes;
SELECT * FROM followers;
SELECT * FROM messages;
SELECT * FROM hashtags;
SELECT * FROM post_hashtags;

