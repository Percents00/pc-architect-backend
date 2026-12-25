-- Повторный запуск сохраняет пользовательские сборки и более свежие цены.
BEGIN;
ALTER TABLE processors ADD COLUMN IF NOT EXISTS power_budget_w smallint CHECK (power_budget_w > 0);
CREATE TABLE IF NOT EXISTS ssds (
    id uuid PRIMARY KEY,
    category_id uuid NOT NULL REFERENCES component_categories (id),
    name varchar(255) NOT NULL,
    source_url varchar(1000) NOT NULL,
    spec_note text NOT NULL DEFAULT '',
    storage_gb integer NOT NULL CHECK (storage_gb > 0),
    interface varchar(80) NOT NULL,
    read_mbps integer NOT NULL CHECK (read_mbps > 0)
);
ALTER TABLE pc_builds ADD COLUMN IF NOT EXISTS ssd_id uuid REFERENCES ssds (id);
CREATE TABLE IF NOT EXISTS component_prices (
    component_id uuid PRIMARY KEY,
    price_rub integer NOT NULL CHECK (price_rub > 0),
    price_url varchar(1000) NOT NULL,
    price_checked_at date NOT NULL
);

INSERT INTO component_categories (id, name, code_slug, display_order) VALUES
    ('12c5403d-d406-5411-8ed7-977ecd8b07fa', 'Накопитель SSD', 'ssd', 7)
ON CONFLICT (id) DO NOTHING;
UPDATE processors SET power_budget_w = 162 WHERE id = 'bfba8c48-1bd4-5587-9e85-cf6a4289e350' AND power_budget_w IS NULL;
UPDATE processors SET power_budget_w = 88 WHERE id = 'd315d47b-ab17-59f5-98ef-64ba277dc1db' AND power_budget_w IS NULL;
UPDATE processors SET power_budget_w = 88 WHERE id = 'e5d6e1da-e73a-5720-a70e-c8564181b954' AND power_budget_w IS NULL;

INSERT INTO processors (id, category_id, name, source_url, socket, base_tdp, supported_memory_type, power_budget_w) VALUES
    ('b89c8591-f0c1-570c-a65a-b7c5a129e5db', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 5 5600X OEM', 'https://www.regard.ru/product/370871/processor-amd-ryzen-5-5600x-oem', 'AM4', 65, 'DDR4', 88),
    ('475ddfe3-4987-5622-81ba-85a6f83af208', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 7 5700X OEM', 'https://www.regard.ru/product/418534/processor-amd-ryzen-7-5700x-oem', 'AM4', 65, 'DDR4', 88),
    ('f2ee576b-0efa-503e-95e3-741c9e50b87a', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 5 7500F OEM', 'https://www.regard.ru/product/661697/processor-amd-ryzen-5-7500f-oem', 'AM5', 65, 'DDR5', 88),
    ('af6d55f3-6452-5a1a-89fa-f54af1511269', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 7 7700 OEM', 'https://www.regard.ru/product/73871/processor-amd-ryzen-7-7700-oem', 'AM5', 65, 'DDR5', 88),
    ('cacfee75-3da8-5ad9-bdc6-e387c679a16f', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 5 8600G OEM', 'https://www.regard.ru/product/665191/processor-amd-ryzen-5-8600g-oem', 'AM5', 65, 'DDR5', 88),
    ('97ebca47-acc7-530f-9007-7132983ee4d3', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 5 9600X OEM', 'https://www.regard.ru/product/703286/processor-amd-ryzen-5-9600x-oem', 'AM5', 65, 'DDR5', 105),
    ('6dd1073c-9589-5e1f-9506-48e3db7c8e38', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 7 9700X OEM', 'https://www.regard.ru/product/702624/processor-amd-ryzen-7-9700x-oem', 'AM5', 65, 'DDR5', 105),
    ('ce37e3c6-9192-52cf-b304-3104b204ba39', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 7 9800X3D OEM', 'https://www.regard.ru/product/718588/processor-amd-ryzen-7-9800x3d-oem', 'AM5', 120, 'DDR5', 160),
    ('85e61a17-8d3d-5e8a-88bf-03f7ca39896e', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 9 9900X OEM', 'https://www.regard.ru/product/702639/processor-amd-ryzen-9-9900x-oem', 'AM5', 120, 'DDR5', 162),
    ('42d7cbfe-51c3-5bc6-ab3e-5867a68a68c8', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 9 9950X OEM', 'https://www.regard.ru/product/707434/processor-amd-ryzen-9-9950x-oem', 'AM5', 170, 'DDR5', 230),
    ('53539b04-ecfe-5d9e-a1e0-b515a49a5c42', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 9 9950X3D OEM', 'https://www.regard.ru/product/736259/processor-amd-ryzen-9-9950x3d-oem', 'AM5', 170, 'DDR5', 230),
    ('8c369d3c-f3f4-5eff-a17b-277269bb50c3', '84476990-95f3-5e53-89c8-ef57985fc539', 'Intel Core i5-12400F OEM', 'https://www.regard.ru/product/421881/processor-intel-core-i5-12400f-oem', 'LGA1700', 65, 'DDR4, DDR5', 117),
    ('18099d35-c07e-55b2-8b97-1ef5e5ef858b', '84476990-95f3-5e53-89c8-ef57985fc539', 'Intel Core i5-14400F OEM', 'https://www.regard.ru/product/662246/processor-intel-core-i5-14400f-oem', 'LGA1700', 65, 'DDR4, DDR5', 148),
    ('641921be-51b5-5ad1-bd16-739b0336d7d3', '84476990-95f3-5e53-89c8-ef57985fc539', 'Intel Core i5-14600KF OEM', 'https://www.regard.ru/product/83145/processor-intel-core-i5-14600kf-oem', 'LGA1700', 125, 'DDR4, DDR5', 181),
    ('c14c2a20-112b-5959-9e25-b7ffd0854651', '84476990-95f3-5e53-89c8-ef57985fc539', 'Intel Core i7-14700KF OEM', 'https://www.regard.ru/product/83914/processor-intel-core-i7-14700kf-oem', 'LGA1700', 125, 'DDR4, DDR5', 253)
ON CONFLICT (id) DO NOTHING;

INSERT INTO motherboards (id, category_id, name, source_url, socket, form_factor, ram_type, ram_slots_count) VALUES
    ('a507c33d-2f57-5051-9a8a-2300eaac8b24', '363e6ab0-42f5-5cea-ac04-835bc996c241', 'MSI A520M-A PRO', 'https://www.regard.ru/product/379419/materinskaia-plata-msi-a520m-a-pro', 'AM4', 'Micro-ATX', 'DDR4', 2),
    ('6cf932f9-3a64-5ccb-812f-28c62bc8180e', '363e6ab0-42f5-5cea-ac04-835bc996c241', 'Gigabyte B550M DS3H AC R2', 'https://www.regard.ru/product/493356/materinskaia-plata-gigabyte-b550m-ds3h-ac-r2', 'AM4', 'Micro-ATX', 'DDR4', 4),
    ('fa28e72b-b072-5758-90ef-580c7eed877a', '363e6ab0-42f5-5cea-ac04-835bc996c241', 'MSI B650M GAMING PLUS WIFI', 'https://www.regard.ru/product/667751/materinskaia-plata-msi-b650m-gaming-plus-wifi', 'AM5', 'Micro-ATX', 'DDR5', 4),
    ('71cee3bb-93ae-5a36-8344-58e4149e6b75', '363e6ab0-42f5-5cea-ac04-835bc996c241', 'MSI PRO B850M-P WIFI', 'https://www.regard.ru/product/521216/materinskaia-plata-msi-pro-b850m-p-wifi', 'AM5', 'Micro-ATX', 'DDR5', 4),
    ('b060789c-59d9-5e83-8f82-84de709b0e52', '363e6ab0-42f5-5cea-ac04-835bc996c241', 'MSI MAG B850 TOMAHAWK WIFI', 'https://www.regard.ru/product/771194/materinskaia-plata-msi-mag-b850-tomahawk-wifi', 'AM5', 'ATX', 'DDR5', 4),
    ('6ca9ec6d-11c5-5e65-98f4-8c7b135b1c77', '363e6ab0-42f5-5cea-ac04-835bc996c241', 'MSI MAG X870E TOMAHAWK WIFI', 'https://www.regard.ru/product/728677/materinskaia-plata-msi-mag-x870e-tomahawk-wifi', 'AM5', 'ATX', 'DDR5', 4),
    ('74b67387-584b-5f01-bde5-c5927be51870', '363e6ab0-42f5-5cea-ac04-835bc996c241', 'ASUS PRIME B760M-K', 'https://www.regard.ru/product/10393/materinskaia-plata-asus-prime-b760m-k', 'LGA1700', 'Micro-ATX', 'DDR5', 2),
    ('9ab6bb1f-dbb4-5401-a8d1-134dec7de0d3', '363e6ab0-42f5-5cea-ac04-835bc996c241', 'MSI PRO B760-P WIFI DDR4', 'https://www.regard.ru/product/467238/materinskaia-plata-msi-pro-b760-p-wifi-ddr4', 'LGA1700', 'ATX', 'DDR4', 4),
    ('1cd4fec2-c3ab-5d56-8fde-3f0596f582b6', '363e6ab0-42f5-5cea-ac04-835bc996c241', 'MSI PRO B760M-A WIFI DDR4', 'https://www.regard.ru/product/475656/materinskaia-plata-msi-pro-b760m-a-wifi-ddr4', 'LGA1700', 'Micro-ATX', 'DDR4', 4),
    ('86ee5562-bb3f-5161-bd78-d03174ed6000', '363e6ab0-42f5-5cea-ac04-835bc996c241', 'MSI PRO H610M-E DDR4', 'https://www.regard.ru/product/447404/materinskaia-plata-msi-pro-h610m-e-ddr4', 'LGA1700', 'Micro-ATX', 'DDR4', 2)
ON CONFLICT (id) DO NOTHING;

INSERT INTO graphics_cards (id, category_id, name, source_url, length_mm, tdp, recommended_psu_wattage, spec_note) VALUES
    ('92825922-bdbc-5ed3-93eb-8f72fbb68c74', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Palit GeForce RTX 3050 StormX 6GB', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 162, 70, 300, 'Мощность по эталонной спецификации NVIDIA.'),
    ('606189d2-5243-572d-8be4-df460291b30d', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'ASUS Dual GeForce RTX 3050 OC V2 8GB', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 200, 130, 550, 'Мощность по эталонной спецификации NVIDIA.'),
    ('83e00218-0271-5471-8552-3993c36e3741', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'MSI GeForce RTX 3060 VENTUS 2X 12G OC', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 235, 170, 550, 'Мощность по эталонной спецификации NVIDIA.'),
    ('8c6432f3-f250-5f0d-999d-503e4236f3c0', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Palit GeForce RTX 3060 Infinity 2 OC 12GB', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 247, 170, 550, 'Мощность по эталонной спецификации NVIDIA.'),
    ('7b6cb5ca-9aaa-5f92-af44-ae5efa75c781', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'AFOX GeForce RTX 3070 Ti Gaming 8GB', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 290, 290, 750, 'Мощность по эталонной спецификации NVIDIA.'),
    ('55ae79b9-f3d2-57fe-ba59-7775a043086e', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Biostar GeForce RTX 3080 10GB VN3816RMT3', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 330, 320, 750, 'Мощность по эталонной спецификации NVIDIA.'),
    ('230db23b-a997-5885-b309-972fa02b67c0', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Biostar GeForce RTX 3090 24GB VN39ASRMF4 OEM', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 267, 350, 750, 'Мощность по эталонной спецификации NVIDIA.'),
    ('41fdbd93-9939-5d76-a5e0-d871e9e9f536', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Palit GeForce RTX 5050 Dual OC 8GB', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 263, 130, 550, 'Мощность по эталонной спецификации NVIDIA.'),
    ('6e05f48b-98b4-5442-b578-6c18051399a5', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Palit GeForce RTX 5060 Dual 8GB', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 262, 145, 550, 'Мощность по эталонной спецификации NVIDIA.'),
    ('7894dd28-e5d9-509d-9c8a-f89ae9851107', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Palit GeForce RTX 5060 Ti Dual 8GB', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 263, 180, 600, 'Мощность по эталонной спецификации NVIDIA.'),
    ('affc09ee-c9e0-5f00-9408-efab6b596865', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Palit GeForce RTX 5060 Ti Infinity 3 16GB', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 292, 180, 600, 'Мощность по эталонной спецификации NVIDIA.'),
    ('4137f947-a193-55b6-8e27-80f5ce59ea7d', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Palit GeForce RTX 5070 Infinity 3 12GB', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 292, 250, 650, 'Мощность по эталонной спецификации NVIDIA.'),
    ('634348ba-3f3c-5dcf-8a84-ff35e7212b74', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Palit GeForce RTX 5070 Ti GamingPro-S 16GB', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 332, 300, 750, 'Мощность по эталонной спецификации NVIDIA.'),
    ('42548e9c-694d-57a5-970a-fb36e407540c', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Palit GeForce RTX 5080 GamingPro 16GB', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 332, 360, 850, 'Мощность по эталонной спецификации NVIDIA.'),
    ('0a7ab04e-4cda-584d-ae33-a96e4a96e51e', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Palit GeForce RTX 5090 GameRock 32GB', 'https://www.nvidia.com/en-us/geforce/graphics-cards/compare/', 332, 575, 1000, 'Мощность по эталонной спецификации NVIDIA.'),
    ('235c7601-2438-5a4b-85ae-2e7c31545d6d', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Sapphire PULSE Radeon RX 9070 XT 16GB', 'https://www.sapphiretech.com/en/consumer/pulse-radeon-rx-9070-xt-16g-gddr6', 320, 304, 750, ''),
    ('51e55dd0-c5c3-59be-b9c7-a543c5401614', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Sapphire PULSE Radeon RX 9060 XT OC 16GB', 'https://www.sapphiretech.com/en/consumer/pulse-radeon-rx-9060-xt-16g-gddr6', 240, 170, 450, '')
ON CONFLICT (id) DO NOTHING;

INSERT INTO ram_modules (id, category_id, name, source_url, memory_type, capacity_gb, height_mm) VALUES
    ('17233c84-1b2b-54b9-8c54-a8f309dda1bf', '89d17184-ffb0-5057-b728-e9126abf2dfe', 'Kingston FURY Beast Black DDR4 16 ГиБ KF432C16BB1/16', 'https://www.regard.ru/product/395210/operativnaia-pamiat-16gb-ddr4-3200mhz-kingston-fury-beast-black-kf432c16bb1-16', 'DDR4', 16, 34)
ON CONFLICT (id) DO NOTHING;

INSERT INTO power_supplies (id, category_id, name, source_url, form_factor, wattage, efficiency_certificate) VALUES
    ('d63b6064-4bbc-5150-8e09-adae1dff29ab', 'f3ed7281-3f05-5a6b-976b-7e78f429fb5f', '650W MSI MAG A650BN', 'https://www.regard.ru/product/425117/blok-pitaniia-650w-msi-mag-a650bn', 'ATX', 650, '80 PLUS Bronze'),
    ('c971e580-2dd5-5e10-874e-fc98aee844de', 'f3ed7281-3f05-5a6b-976b-7e78f429fb5f', '850W MSI MAG A850GL PCIE5', 'https://www.regard.ru/product/668145/blok-pitaniia-850w-msi-mag-a850gl-pcie5', 'ATX', 850, '80 PLUS Gold'),
    ('8130d650-882f-578d-8a40-457694f22c12', 'f3ed7281-3f05-5a6b-976b-7e78f429fb5f', '750W MSI MAG A750GL PCIE5', 'https://www.regard.ru/product/723349/blok-pitaniia-750w-msi-mag-a750gl-pcie5', 'ATX', 750, '80 PLUS Gold'),
    ('161e954a-2add-54a6-aa1b-fba327e8eb39', 'f3ed7281-3f05-5a6b-976b-7e78f429fb5f', '1000W GamerStorm (DeepCool) PQ1000G', 'https://www.regard.ru/product/521557/blok-pitaniia-1000w-gamerstorm-deepcool-pq1000g', 'ATX', 1000, '80 PLUS Gold'),
    ('4fae1b82-6b72-52ca-abe0-22961c71c08a', 'f3ed7281-3f05-5a6b-976b-7e78f429fb5f', '1200W GamerStorm (DeepCool) PQ1200G', 'https://www.regard.ru/product/521558/blok-pitaniia-1200w-gamerstorm-deepcool-pq1200g', 'ATX', 1200, '80 PLUS Gold'),
    ('a28e6e5f-5a91-5422-bc5d-f3585aba50b0', 'f3ed7281-3f05-5a6b-976b-7e78f429fb5f', '750W Seasonic Core GC-750 ATX 3.1', 'https://www.regard.ru/product/789795/blok-pitaniia-750w-seasonic-core-gc-750-atx-31', 'ATX', 750, '80 PLUS Gold'),
    ('cc84dfe3-e4cd-5bdc-bf19-ca20d83a4f8a', 'f3ed7281-3f05-5a6b-976b-7e78f429fb5f', '850W Seasonic Core GC-850 ATX 3.1', 'https://www.regard.ru/product/789797/blok-pitaniia-850w-seasonic-core-gc-850-atx-31', 'ATX', 850, '80 PLUS Gold')
ON CONFLICT (id) DO NOTHING;

INSERT INTO pc_cases (id, category_id, name, source_url, supported_motherboard_formats, max_gpu_length_mm, max_cooler_height_mm) VALUES
    ('f8f70cc8-40d7-5de0-b3e3-366d1854dbd6', '71f5cbf4-aff5-53ce-93ac-21f115d9017a', 'DeepCool CH560 ARGB Black', 'https://www.regard.ru/product/75131/korpus-deepcool-ch560-argb-black', ARRAY['E-ATX', 'ATX', 'Micro-ATX', 'Mini-ITX'], 380, 175),
    ('bea0d5f7-5dbd-5a9d-ad5e-04f45b1c92c4', '71f5cbf4-aff5-53ce-93ac-21f115d9017a', 'Lian Li Lancool 216X Black', 'https://www.regard.ru/product/37281/korpus-lian-li-lancool-216x-black', ARRAY['E-ATX', 'ATX', 'Micro-ATX', 'Mini-ITX'], 392, 180),
    ('b5c957b8-18ff-5445-97e6-d94ea23c435b', '71f5cbf4-aff5-53ce-93ac-21f115d9017a', 'MONTECH KING 95 PRO Black', 'https://www.regard.ru/product/713299/korpus-montech-king-95-pro-black', ARRAY['ATX', 'Micro-ATX', 'Mini-ITX'], 420, 175),
    ('282fc2b2-0efd-52e6-a3f5-032ca0801681', '71f5cbf4-aff5-53ce-93ac-21f115d9017a', 'DeepCool MATREXX 30 SI Black', 'https://www.regard.ru/product/351392/korpus-deepcool-matrexx-30-si-black', ARRAY['Micro-ATX', 'Mini-ITX'], 250, 151)
ON CONFLICT (id) DO NOTHING;

INSERT INTO coolers (id, category_id, name, source_url, max_tdp_dissipation, height_mm, supported_sockets) VALUES
    ('c25c910f-d097-5e96-885c-ba51750b67ae', '369d1486-81a7-51ed-ade2-a9b48b15a233', 'DeepCool AG300', 'https://www.regard.ru/product/457119/kuler-deepcool-ag300', 150, 129, ARRAY['AM5', 'AM4', 'LGA1851', 'LGA1700', 'LGA1200', 'LGA1151', 'LGA1150', 'LGA1155', 'LGA1156']),
    ('10e651b6-7ff1-5df5-aac5-43c2dbca6d3a', '369d1486-81a7-51ed-ade2-a9b48b15a233', 'DeepCool ASSASSIN IV', 'https://www.regard.ru/product/9843/kuler-deepcool-assassin-iv', 280, 164, ARRAY['AM5', 'AM4', 'LGA1851', 'LGA1700', 'LGA1200', 'LGA1151', 'LGA1150', 'LGA1155', 'LGA1156', 'LGA2011', 'LGA2011-3', 'LGA2066']),
    ('df97f833-ed36-55b1-aecf-3b5a148c5fe7', '369d1486-81a7-51ed-ade2-a9b48b15a233', 'Be Quiet Dark Rock Pro 5', 'https://www.regard.ru/product/664710/kuler-be-quiet-dark-rock-pro-5', 270, 168, ARRAY['AM5', 'AM4', 'LGA1851', 'LGA1700', 'LGA1200', 'LGA1151', 'LGA1150', 'LGA1155', 'LGA1156'])
ON CONFLICT (id) DO NOTHING;

INSERT INTO ssds (id, category_id, name, source_url, storage_gb, interface, read_mbps) VALUES
    ('bd5f0b8a-06fb-58d3-ab67-9cead7c18c47', '12c5403d-d406-5411-8ed7-977ecd8b07fa', 'Kingston NV3 500GB', 'https://www.regard.ru/product/699697/nakopitel-ssd-500gb-kingston-nv3-snv3s-500g', 500, 'M.2 2280 NVMe', 5000),
    ('a747cf6b-6cdb-5387-8e8f-bd8df38ceafb', '12c5403d-d406-5411-8ed7-977ecd8b07fa', 'Kingston NV3 1TB', 'https://www.regard.ru/product/699695/nakopitel-ssd-1tb-kingston-nv3-snv3s-1000g', 1000, 'M.2 2280 NVMe', 6000),
    ('806e03f8-dae8-5abc-b6de-3577a2573b52', '12c5403d-d406-5411-8ed7-977ecd8b07fa', 'Kingston NV3 2TB', 'https://www.regard.ru/product/699696/nakopitel-ssd-2tb-kingston-nv3-snv3s-2000g', 2000, 'M.2 2280 NVMe', 6000),
    ('a833a3ea-4cfb-5c85-842f-0a8ec0dbc7a6', '12c5403d-d406-5411-8ed7-977ecd8b07fa', 'Samsung 990 PRO 1TB', 'https://www.regard.ru/product/459278/nakopitel-ssd-1tb-samsung-990-pro-mz-v9p1t0bw', 1000, 'M.2 2280 NVMe', 7450),
    ('11da980b-4756-53ed-a7c9-131c1c4eaa41', '12c5403d-d406-5411-8ed7-977ecd8b07fa', 'Samsung 990 PRO 2TB', 'https://www.regard.ru/product/459279/nakopitel-ssd-2tb-samsung-990-pro-mz-v9p2t0bw', 2000, 'M.2 2280 NVMe', 7450),
    ('51ad0d8c-0bb5-5ad3-ba60-9671d15e2177', '12c5403d-d406-5411-8ed7-977ecd8b07fa', 'Samsung 990 PRO 4TB', 'https://www.regard.ru/product/656775/nakopitel-ssd-4tb-samsung-990-pro-mz-v9p4t0bw', 4000, 'M.2 2280 NVMe', 7450),
    ('0d005b14-3190-5847-b9ac-9c906283c8ba', '12c5403d-d406-5411-8ed7-977ecd8b07fa', 'Samsung 990 EVO Plus 1TB', 'https://www.regard.ru/product/724150/nakopitel-ssd-1tb-samsung-990-evo-plus-mz-v9s1t0bw', 1000, 'M.2 2280 NVMe', 7150),
    ('f0f045d5-9974-523c-a87d-e9a628469b56', '12c5403d-d406-5411-8ed7-977ecd8b07fa', 'Samsung 990 EVO Plus 2TB', 'https://www.regard.ru/product/724904/nakopitel-ssd-2tb-samsung-990-evo-plus-mz-v9s2t0bw', 2000, 'M.2 2280 NVMe', 7250),
    ('99964f88-6470-5ea9-b33a-093bca64e2c5', '12c5403d-d406-5411-8ed7-977ecd8b07fa', 'WD Black SN7100 1TB', 'https://www.regard.ru/product/738787/nakopitel-ssd-1tb-wd-black-sn7100-wds100t4x0e', 1000, 'M.2 2280 NVMe', 7250)
ON CONFLICT (id) DO NOTHING;

INSERT INTO component_prices (component_id, price_rub, price_url, price_checked_at) VALUES
    ('bfba8c48-1bd4-5587-9e85-cf6a4289e350', 28720, 'https://www.regard.ru/product/73872/processor-amd-ryzen-7-7800x3d-oem', '2026-12-20'),
    ('d315d47b-ab17-59f5-98ef-64ba277dc1db', 11450, 'https://www.regard.ru/product/418665/processor-amd-ryzen-5-5600-oem', '2026-12-20'),
    ('e5d6e1da-e73a-5720-a70e-c8564181b954', 16399, 'https://www.dns-shop.ru/product/93478ee7e957ed20/processor-amd-ryzen-5-7600-oem/', '2026-12-20'),
    ('417eface-2505-5c96-a3d7-c7ab3e8a6922', 34400, 'https://andpro.ru/catalog/computer_hardware/motherboards/materinskaya_plata_asus_rog_strix_b650e_e_gaming_wifi_atx_amd_am5_rog_strix_b650e_e_gaming_wifi/', '2026-12-20'),
    ('a3770a73-3cdd-5906-9280-6a39e373c82b', 12999, 'https://www.dns-shop.ru/product/232aa9fcb9a11b80/materinskaa-plata-msi-b550m-pro-vdh-wifi/', '2026-12-20'),
    ('68a20c48-9e74-5a41-8583-b97b3e36ab71', 15700, 'https://moscow.e2e4online.ru/catalog/item/materinskaya-plata-msi-pro-b650m-a-wifi-am5-amd-b650-1149236/', '2026-12-20'),
    ('e58899ac-92a2-5adf-9732-6431649c2dfb', 140230, 'https://neonbit.tech/product/videokarta-msi-geforce-rtx-4070-ti-super-ventus-3x-oc-16-gb-253/', '2026-12-20'),
    ('70bbb098-01e6-56c2-b731-9f28338dbb5d', 39805, 'https://tech1and.ru/p/videokarta-msi-rtx4060-ventus-2x-black-8gb-oc-gddr6-128-bit-dpx3-hdmi-atx-2fan/', '2026-12-20'),
    ('fc5b42f7-c136-52c1-88a0-70bf6b71f1d7', 180990, 'https://wishmaster.me/products/videokarta_msi_geforce_rtx_4080_super_16384mb_ventus_3x_16_gb_rtx_4080_super_16g_ventus_3x_16_gb_1xhdmi_3xdp_ret/videokarta_msi_geforce_rtx_4080_super_16384mb_ventus_3x_16_gb_rtx_4080_super_16g_ventus_3x_16_gb_1xhdmi_3xdp_ret_chyernyy/', '2026-12-20'),
    ('df9c4df6-a6ec-5dc1-9118-9ef58caa0018', 31999, 'https://www.dns-shop.ru/product/887be87dfb2ced20/operativnaa-pamat-ddr5-udimm-kingston-fury-beast-black-kf556c40bb-16-16-gb/', '2026-12-20'),
    ('a6b771a9-15d7-560d-a908-776329b92616', 9884, 'https://www.apltech.ru/tovar/298374/kingston-fury-beast-black-rtl-gaming-kf432c16bb8', '2026-12-20'),
    ('0f61c4c1-21e4-5db8-824d-af86e943b7f5', 64200, 'https://lifebook-shop.ru/catalog/pc-components/ram/kf556c40bb_32/', '2026-12-20'),
    ('58dbf284-daad-5145-997a-73c7c20cdded', 13829, 'https://compute.ru/index.php?id=974546&r=item%2Findex', '2026-12-20'),
    ('dff3b977-970e-5256-b704-c0208e174ecf', 7948, 'https://market.yandex.ru/card/corsair-blok-pitaniya-kompyutera-cv450-450-vt-cp-9020209-eu/5896094332', '2026-12-20'),
    ('0662738d-7d20-510f-9808-ae623f391222', 19800, 'https://evens-pc.ru/catalog/komplektuyushhie-dlya-pk/bloki-pitaniya/1000-2000w/blok-pitaniya-1000w-seasonic-focus-gx-1000-80-gold-apfc-3x62-16-pin', '2026-12-20'),
    ('ceff7290-2b36-532a-82fc-5c040e5f4713', 34020, 'https://obuvnov.ru/elektronika/korpuskompyuternyyfr-28852061/', '2026-12-20'),
    ('7fbcbc7b-5d99-5e8a-b352-4372b1a82578', 13499, 'https://pcstonks.com/catalog/4443-korpus-fractal-design-pop-mini-air-rgb-belyj', '2026-12-20'),
    ('c988e500-020d-5ffd-b9a1-db8f75eb3f23', 24740, 'https://www.regard.ru/product/466594/korpus-fractal-design-north-charcoal-black-tg-dark', '2026-12-20'),
    ('0ad31dc7-d5f0-5ee7-8e9a-9ce713dbf9ec', 2270, 'https://www.regard.ru/product/418473/kuler-deepcool-ak400', '2026-12-20'),
    ('a96718f8-86e2-5bc3-bac8-146b4f70536b', 1699, 'https://www.dns-shop.ru/product/3f6f629ce633ed20/kuler-dla-processora-deepcool-ag400-r-ag400-bknnmn-g-1-cernyj/', '2026-12-20'),
    ('4e74927f-e143-5755-95f0-c53efd453f5a', 5540, 'https://www.regard.ru/product/414751/kuler-deepcool-ak620', '2026-12-20'),
    ('b89c8591-f0c1-570c-a65a-b7c5a129e5db', 12040, 'https://www.regard.ru/product/370871/processor-amd-ryzen-5-5600x-oem', '2026-12-20'),
    ('475ddfe3-4987-5622-81ba-85a6f83af208', 14710, 'https://www.regard.ru/product/418534/processor-amd-ryzen-7-5700x-oem', '2026-12-20'),
    ('f2ee576b-0efa-503e-95e3-741c9e50b87a', 12690, 'https://www.regard.ru/product/661697/processor-amd-ryzen-5-7500f-oem', '2026-12-20'),
    ('af6d55f3-6452-5a1a-89fa-f54af1511269', 18420, 'https://www.regard.ru/product/73871/processor-amd-ryzen-7-7700-oem', '2026-12-20'),
    ('cacfee75-3da8-5ad9-bdc6-e387c679a16f', 15260, 'https://www.regard.ru/product/665191/processor-amd-ryzen-5-8600g-oem', '2026-12-20'),
    ('97ebca47-acc7-530f-9007-7132983ee4d3', 18150, 'https://www.regard.ru/product/703286/processor-amd-ryzen-5-9600x-oem', '2026-12-20'),
    ('6dd1073c-9589-5e1f-9506-48e3db7c8e38', 23990, 'https://www.regard.ru/product/702624/processor-amd-ryzen-7-9700x-oem', '2026-12-20'),
    ('ce37e3c6-9192-52cf-b304-3104b204ba39', 41490, 'https://www.regard.ru/product/718588/processor-amd-ryzen-7-9800x3d-oem', '2026-12-20'),
    ('85e61a17-8d3d-5e8a-88bf-03f7ca39896e', 36580, 'https://www.regard.ru/product/702639/processor-amd-ryzen-9-9900x-oem', '2026-12-20'),
    ('42d7cbfe-51c3-5bc6-ab3e-5867a68a68c8', 44920, 'https://www.regard.ru/product/707434/processor-amd-ryzen-9-9950x-oem', '2026-12-20'),
    ('53539b04-ecfe-5d9e-a1e0-b515a49a5c42', 64770, 'https://www.regard.ru/product/736259/processor-amd-ryzen-9-9950x3d-oem', '2026-12-20'),
    ('8c369d3c-f3f4-5eff-a17b-277269bb50c3', 11870, 'https://www.regard.ru/product/421881/processor-intel-core-i5-12400f-oem', '2026-12-20'),
    ('18099d35-c07e-55b2-8b97-1ef5e5ef858b', 14120, 'https://www.regard.ru/product/662246/processor-intel-core-i5-14400f-oem', '2026-12-20'),
    ('641921be-51b5-5ad1-bd16-739b0336d7d3', 20420, 'https://www.regard.ru/product/83145/processor-intel-core-i5-14600kf-oem', '2026-12-20'),
    ('c14c2a20-112b-5959-9e25-b7ffd0854651', 33650, 'https://www.regard.ru/product/83914/processor-intel-core-i7-14700kf-oem', '2026-12-20'),
    ('a507c33d-2f57-5051-9a8a-2300eaac8b24', 5820, 'https://www.regard.ru/product/379419/materinskaia-plata-msi-a520m-a-pro', '2026-12-20'),
    ('6cf932f9-3a64-5ccb-812f-28c62bc8180e', 10160, 'https://www.regard.ru/product/493356/materinskaia-plata-gigabyte-b550m-ds3h-ac-r2', '2026-12-20'),
    ('fa28e72b-b072-5758-90ef-580c7eed877a', 16320, 'https://www.regard.ru/product/667751/materinskaia-plata-msi-b650m-gaming-plus-wifi', '2026-12-20'),
    ('71cee3bb-93ae-5a36-8344-58e4149e6b75', 16750, 'https://www.regard.ru/product/521216/materinskaia-plata-msi-pro-b850m-p-wifi', '2026-12-20'),
    ('b060789c-59d9-5e83-8f82-84de709b0e52', 24820, 'https://www.regard.ru/product/771194/materinskaia-plata-msi-mag-b850-tomahawk-wifi', '2026-12-20'),
    ('6ca9ec6d-11c5-5e65-98f4-8c7b135b1c77', 36680, 'https://www.regard.ru/product/728677/materinskaia-plata-msi-mag-x870e-tomahawk-wifi', '2026-12-20'),
    ('74b67387-584b-5f01-bde5-c5927be51870', 8710, 'https://www.regard.ru/product/10393/materinskaia-plata-asus-prime-b760m-k', '2026-12-20'),
    ('9ab6bb1f-dbb4-5401-a8d1-134dec7de0d3', 14380, 'https://www.regard.ru/product/467238/materinskaia-plata-msi-pro-b760-p-wifi-ddr4', '2026-12-20'),
    ('1cd4fec2-c3ab-5d56-8fde-3f0596f582b6', 14090, 'https://www.regard.ru/product/475656/materinskaia-plata-msi-pro-b760m-a-wifi-ddr4', '2026-12-20'),
    ('86ee5562-bb3f-5161-bd78-d03174ed6000', 6690, 'https://www.regard.ru/product/447404/materinskaia-plata-msi-pro-h610m-e-ddr4', '2026-12-20'),
    ('92825922-bdbc-5ed3-93eb-8f72fbb68c74', 33780, 'https://www.regard.ru/product/712143/videokarta-nvidia-geforce-rtx-3050-palit-stormx-6gb-ne63050018je-1072f', '2026-12-20'),
    ('606189d2-5243-572d-8be4-df460291b30d', 42270, 'https://www.regard.ru/product/10398/videokarta-nvidia-geforce-rtx-3050-asus-8gb-dual-rtx3050-o8g-v2', '2026-12-20'),
    ('83e00218-0271-5471-8552-3993c36e3741', 53990, 'https://www.regard.ru/product/381515/videokarta-nvidia-geforce-rtx-3060-msi-12gb-rtx-3060-ventus-2x-12g-oc', '2026-12-20'),
    ('8c6432f3-f250-5f0d-999d-503e4236f3c0', 51990, 'https://www.regard.ru/product/795365/videokarta-nvidia-geforce-rtx-3060-palit-infinity-2-oc-12gb-ne63060u19k9-pg190l', '2026-12-20'),
    ('7b6cb5ca-9aaa-5f92-af44-ae5efa75c781', 67460, 'https://www.regard.ru/product/724487/videokarta-nvidia-geforce-rtx-3070-ti-afox-8gb-af3070ti-8gd6xh7-v2', '2026-12-20'),
    ('55ae79b9-f3d2-57fe-ba59-7775a043086e', 75560, 'https://www.regard.ru/product/1059222/videokarta-nvidia-geforce-rtx-3080-biostar-10gb-vn3816rmt3', '2026-12-20'),
    ('230db23b-a997-5885-b309-972fa02b67c0', 264990, 'https://www.regard.ru/product/1056364/videokarta-nvidia-geforce-rtx-3090-biostar-24gb-vn39asrmf4-oem', '2026-12-20'),
    ('41fdbd93-9939-5d76-a5e0-d871e9e9f536', 62640, 'https://www.regard.ru/product/749368/videokarta-nvidia-geforce-rtx-5050-palit-dual-oc-8gb-ne65050s19p1-gb2070d', '2026-12-20'),
    ('6e05f48b-98b4-5442-b578-6c18051399a5', 71990, 'https://www.regard.ru/product/500482/videokarta-nvidia-geforce-rtx-5060-palit-dual-8gb-ne75060019p1-gb2063d', '2026-12-20'),
    ('7894dd28-e5d9-509d-9c8a-f89ae9851107', 76990, 'https://www.regard.ru/product/740959/videokarta-nvidia-geforce-rtx-5060-ti-palit-dual-8gb-ne7506t019p1-gb2062d', '2026-12-20'),
    ('affc09ee-c9e0-5f00-9408-efab6b596865', 128440, 'https://www.regard.ru/product/740923/videokarta-nvidia-geforce-rtx-5060-ti-palit-infinity-3-16gb-ne7506t019t1-gb2061s', '2026-12-20'),
    ('4137f947-a193-55b6-8e27-80f5ce59ea7d', 153990, 'https://www.regard.ru/product/737606/videokarta-nvidia-geforce-rtx-5070-palit-infinity-3-12gb-ne75070019k9-gb2050s', '2026-12-20'),
    ('634348ba-3f3c-5dcf-8a84-ff35e7212b74', 216360, 'https://www.regard.ru/product/535167/videokarta-nvidia-geforce-rtx-5070-ti-palit-gamingpro-s-16gb-ne7507t019t2-gb2031u', '2026-12-20'),
    ('42548e9c-694d-57a5-970a-fb36e407540c', 269990, 'https://www.regard.ru/product/725971/videokarta-nvidia-geforce-rtx-5080-palit-gamingpro-16gb-ne75080019t2-gb2031a', '2026-12-20'),
    ('0a7ab04e-4cda-584d-ae33-a96e4a96e51e', 869990, 'https://www.regard.ru/product/732202/videokarta-nvidia-geforce-rtx-5090-palit-gamerock-32gb-ne75090019r5-gb2020g', '2026-12-20'),
    ('235c7601-2438-5a4b-85ae-2e7c31545d6d', 157350, 'https://www.regard.ru/product/737761/videokarta-amd-radeon-rx-9070-xt-sapphire-pulse-16gb-11348-03-20g', '2026-12-20'),
    ('51e55dd0-c5c3-59be-b9c7-a543c5401614', 94990, 'https://www.regard.ru/product/500978/videokarta-amd-radeon-rx-9060-xt-sapphire-pulse-gaming-oc-16gb-11350-03-20g', '2026-12-20'),
    ('17233c84-1b2b-54b9-8c54-a8f309dda1bf', 20490, 'https://www.regard.ru/product/395210/operativnaia-pamiat-16gb-ddr4-3200mhz-kingston-fury-beast-black-kf432c16bb1-16', '2026-12-20'),
    ('d63b6064-4bbc-5150-8e09-adae1dff29ab', 4920, 'https://www.regard.ru/product/425117/blok-pitaniia-650w-msi-mag-a650bn', '2026-12-20'),
    ('c971e580-2dd5-5e10-874e-fc98aee844de', 9480, 'https://www.regard.ru/product/668145/blok-pitaniia-850w-msi-mag-a850gl-pcie5', '2026-12-20'),
    ('8130d650-882f-578d-8a40-457694f22c12', 7980, 'https://www.regard.ru/product/723349/blok-pitaniia-750w-msi-mag-a750gl-pcie5', '2026-12-20'),
    ('161e954a-2add-54a6-aa1b-fba327e8eb39', 10290, 'https://www.regard.ru/product/521557/blok-pitaniia-1000w-gamerstorm-deepcool-pq1000g', '2026-12-20'),
    ('4fae1b82-6b72-52ca-abe0-22961c71c08a', 11660, 'https://www.regard.ru/product/521558/blok-pitaniia-1200w-gamerstorm-deepcool-pq1200g', '2026-12-20'),
    ('a28e6e5f-5a91-5422-bc5d-f3585aba50b0', 8220, 'https://www.regard.ru/product/789795/blok-pitaniia-750w-seasonic-core-gc-750-atx-31', '2026-12-20'),
    ('cc84dfe3-e4cd-5bdc-bf19-ca20d83a4f8a', 10040, 'https://www.regard.ru/product/789797/blok-pitaniia-850w-seasonic-core-gc-850-atx-31', '2026-12-20'),
    ('f8f70cc8-40d7-5de0-b3e3-366d1854dbd6', 10890, 'https://www.regard.ru/product/75131/korpus-deepcool-ch560-argb-black', '2026-12-20'),
    ('bea0d5f7-5dbd-5a9d-ad5e-04f45b1c92c4', 9730, 'https://www.regard.ru/product/37281/korpus-lian-li-lancool-216x-black', '2026-12-20'),
    ('b5c957b8-18ff-5445-97e6-d94ea23c435b', 14310, 'https://www.regard.ru/product/713299/korpus-montech-king-95-pro-black', '2026-12-20'),
    ('282fc2b2-0efd-52e6-a3f5-032ca0801681', 3940, 'https://www.regard.ru/product/351392/korpus-deepcool-matrexx-30-si-black', '2026-12-20'),
    ('c25c910f-d097-5e96-885c-ba51750b67ae', 1210, 'https://www.regard.ru/product/457119/kuler-deepcool-ag300', '2026-12-20'),
    ('10e651b6-7ff1-5df5-aac5-43c2dbca6d3a', 8350, 'https://www.regard.ru/product/9843/kuler-deepcool-assassin-iv', '2026-12-20'),
    ('df97f833-ed36-55b1-aecf-3b5a148c5fe7', 12530, 'https://www.regard.ru/product/664710/kuler-be-quiet-dark-rock-pro-5', '2026-12-20'),
    ('bd5f0b8a-06fb-58d3-ab67-9cead7c18c47', 10700, 'https://www.regard.ru/product/699697/nakopitel-ssd-500gb-kingston-nv3-snv3s-500g', '2026-12-20'),
    ('a747cf6b-6cdb-5387-8e8f-bd8df38ceafb', 16490, 'https://www.regard.ru/product/699695/nakopitel-ssd-1tb-kingston-nv3-snv3s-1000g', '2026-12-20'),
    ('806e03f8-dae8-5abc-b6de-3577a2573b52', 27990, 'https://www.regard.ru/product/699696/nakopitel-ssd-2tb-kingston-nv3-snv3s-2000g', '2026-12-20'),
    ('a833a3ea-4cfb-5c85-842f-0a8ec0dbc7a6', 26990, 'https://www.regard.ru/product/459278/nakopitel-ssd-1tb-samsung-990-pro-mz-v9p1t0bw', '2026-12-20'),
    ('11da980b-4756-53ed-a7c9-131c1c4eaa41', 43490, 'https://www.regard.ru/product/459279/nakopitel-ssd-2tb-samsung-990-pro-mz-v9p2t0bw', '2026-12-20'),
    ('51ad0d8c-0bb5-5ad3-ba60-9671d15e2177', 88990, 'https://www.regard.ru/product/656775/nakopitel-ssd-4tb-samsung-990-pro-mz-v9p4t0bw', '2026-12-20'),
    ('0d005b14-3190-5847-b9ac-9c906283c8ba', 25320, 'https://www.regard.ru/product/724150/nakopitel-ssd-1tb-samsung-990-evo-plus-mz-v9s1t0bw', '2026-12-20'),
    ('f0f045d5-9974-523c-a87d-e9a628469b56', 36030, 'https://www.regard.ru/product/724904/nakopitel-ssd-2tb-samsung-990-evo-plus-mz-v9s2t0bw', '2026-12-20'),
    ('99964f88-6470-5ea9-b33a-093bca64e2c5', 20990, 'https://www.regard.ru/product/738787/nakopitel-ssd-1tb-wd-black-sn7100-wds100t4x0e', '2026-12-20')
ON CONFLICT (component_id) DO UPDATE SET
    price_rub = excluded.price_rub, price_url = excluded.price_url, price_checked_at = excluded.price_checked_at
WHERE component_prices.price_checked_at < excluded.price_checked_at;

COMMIT;
