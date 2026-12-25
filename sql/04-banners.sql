-- При повторном запуске не восстанавливаем удалённые администратором баннеры.
DO $$
BEGIN
    IF to_regclass('site_banners') IS NULL THEN
        CREATE TABLE site_banners (
            id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
            title varchar(70) NOT NULL,
            subtitle varchar(120) NOT NULL DEFAULT '',
            image text NOT NULL DEFAULT '',
            target_url varchar(1000) NOT NULL,
            active boolean NOT NULL DEFAULT true,
            created_at timestamptz NOT NULL DEFAULT now()
        );
        INSERT INTO site_banners (title, subtitle, target_url, created_at) VALUES
            ('Яндекс Музыка', 'Музыка, подкасты и аудиокниги в одном приложении',
             'https://music.yandex.ru/', now()),
            ('Кинопоиск', 'Выберите фильм или сериал на вечер',
             'https://www.kinopoisk.ru/', now() - interval '1 second');
    ELSIF EXISTS (
        SELECT 1 FROM pg_attribute WHERE attrelid = 'site_banners'::regclass
            AND attname = 'image' AND atttypid = 'varchar'::regtype
    ) THEN
        ALTER TABLE site_banners ALTER COLUMN image TYPE text, ALTER COLUMN image SET DEFAULT '';
        UPDATE site_banners SET title = 'Яндекс Музыка',
            subtitle = 'Музыка, подкасты и аудиокниги в одном приложении', target_url = 'https://music.yandex.ru/'
        WHERE title = 'GeForce RTX для игр' AND image = 'gpu' AND target_url = '#/catalog?category=gpu&q=RTX'
          AND subtitle = 'Сравните видеокарты по цене и энергопотреблению';
        UPDATE site_banners SET title = 'Кинопоиск',
            subtitle = 'Выберите фильм или сериал на вечер', target_url = 'https://www.kinopoisk.ru/'
        WHERE title = 'Больше места для игр' AND image = 'ssd' AND target_url = '#/catalog?category=ssd'
          AND subtitle = 'Подберите SSD по объёму и скорости чтения';
        -- Убираем коды комплектующих. Личные объявления с внутренней ссылкой остаются в панели.
        UPDATE site_banners SET image = '', active = active AND target_url LIKE 'https://%';
    END IF;
END $$;
