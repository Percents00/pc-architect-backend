-- Demo data for a new PostgreSQL volume.
BEGIN;

INSERT INTO component_categories (id, name, code_slug, display_order) VALUES
    ('84476990-95f3-5e53-89c8-ef57985fc539', 'Процессор (CPU)', 'cpu', 0),
    ('363e6ab0-42f5-5cea-ac04-835bc996c241', 'Материнская плата', 'motherboard', 1),
    ('4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'Видеокарта (GPU)', 'gpu', 2),
    ('89d17184-ffb0-5057-b728-e9126abf2dfe', 'Оперативная память (RAM)', 'ram', 3),
    ('f3ed7281-3f05-5a6b-976b-7e78f429fb5f', 'Блок питания (PSU)', 'psu', 4),
    ('71f5cbf4-aff5-53ce-93ac-21f115d9017a', 'Корпус', 'case', 5),
    ('369d1486-81a7-51ed-ade2-a9b48b15a233', 'Система охлаждения (Cooler)', 'cooler', 6);

INSERT INTO processors (id, category_id, name, socket, base_tdp, supported_memory_type, source_url, spec_note) VALUES
    ('bfba8c48-1bd4-5587-9e85-cf6a4289e350', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 7 7800X3D', 'AM5', 120, 'DDR5', 'https://www.amd.com/en/products/processors/desktops/ryzen/7000-series/amd-ryzen-7-7800x3d.html', ''),
    ('d315d47b-ab17-59f5-98ef-64ba277dc1db', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 5 5600', 'AM4', 65, 'DDR4', 'https://www.amd.com/en/support/downloads/drivers.html/processors/ryzen/ryzen-5000-series/amd-ryzen-5-5600.html', ''),
    ('e5d6e1da-e73a-5720-a70e-c8564181b954', '84476990-95f3-5e53-89c8-ef57985fc539', 'AMD Ryzen 5 7600', 'AM5', 65, 'DDR5', 'https://www.amd.com/en/products/processors/desktops/ryzen/7000-series/amd-ryzen-5-7600.html', '');

INSERT INTO motherboards (id, category_id, name, socket, form_factor, ram_type, ram_slots_count, source_url, spec_note) VALUES
    ('417eface-2505-5c96-a3d7-c7ab3e8a6922', '363e6ab0-42f5-5cea-ac04-835bc996c241', 'ASUS ROG STRIX B650E-E GAMING WIFI', 'AM5', 'ATX', 'DDR5', 4, 'https://rog.asus.com/motherboards/rog-strix/rog-strix-b650e-e-gaming-wifi-model/spec/', ''),
    ('a3770a73-3cdd-5906-9280-6a39e373c82b', '363e6ab0-42f5-5cea-ac04-835bc996c241', 'MSI B550M PRO-VDH WIFI', 'AM4', 'Micro-ATX', 'DDR4', 4, 'https://www.msi.com/Motherboard/B550M-PRO-VDH-WIFI/Specification', ''),
    ('68a20c48-9e74-5a41-8583-b97b3e36ab71', '363e6ab0-42f5-5cea-ac04-835bc996c241', 'MSI PRO B650M-A WIFI', 'AM5', 'Micro-ATX', 'DDR5', 4, 'https://us.msi.com/Motherboard/PRO-B650M-A-WIFI/Specification', '');

INSERT INTO graphics_cards (id, category_id, name, length_mm, tdp, recommended_psu_wattage, source_url, spec_note) VALUES
    ('e58899ac-92a2-5adf-9732-6431649c2dfb', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'MSI GeForce RTX 4070 Ti SUPER 16G VENTUS 3X OC', 308, 285, 700, 'https://pl-store.msi.com/products/geforce-rtx-4070-ti-super-16g-ventus-3x-oc', ''),
    ('70bbb098-01e6-56c2-b731-9f28338dbb5d', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'MSI GeForce RTX 4060 VENTUS 2X BLACK 8G OC', 199, 120, 550, 'https://www.msi.com/Graphics-Card/GeForce-RTX-4060-VENTUS-2X-BLACK-8G-OC/Specification', 'Производитель указывает 115 или 120 Вт; для расчёта принято 120 Вт.'),
    ('fc5b42f7-c136-52c1-88a0-70bf6b71f1d7', '4fafa2d8-7b15-5595-a868-fba07ffa6dde', 'MSI GeForce RTX 4080 SUPER 16G VENTUS 3X', 322, 320, 750, 'https://www.msi.com/Graphics-Card/GeForce-RTX-4080-SUPER-16G-VENTUS-3X/Specification', '');

INSERT INTO ram_modules (id, category_id, name, memory_type, capacity_gb, height_mm, source_url, spec_note) VALUES
    ('df9c4df6-a6ec-5dc1-9118-9ef58caa0018', '89d17184-ffb0-5057-b728-e9126abf2dfe', 'Kingston FURY Beast DDR5 16 ГиБ KF556C40BB-16', 'DDR5', 16, 35, 'https://www.kingston.com/datasheets/KF556C40BB-16.pdf', 'Высота 34,9 мм округлена вверх до 35 мм.'),
    ('a6b771a9-15d7-560d-a908-776329b92616', '89d17184-ffb0-5057-b728-e9126abf2dfe', 'Kingston FURY Beast DDR4 8 ГиБ KF432C16BB/8', 'DDR4', 8, 34, 'https://www.kingston.com/datasheets/KF432C16BB_8.pdf', ''),
    ('0f61c4c1-21e4-5db8-824d-af86e943b7f5', '89d17184-ffb0-5057-b728-e9126abf2dfe', 'Kingston FURY Beast DDR5 32 ГиБ KF556C40BB-32', 'DDR5', 32, 35, 'https://www.kingston.com/datasheets/KF556C40BB-32.pdf', 'Высота 34,9 мм округлена вверх до 35 мм.');

INSERT INTO power_supplies (id, category_id, name, wattage, form_factor, efficiency_certificate, source_url, spec_note) VALUES
    ('58dbf284-daad-5145-997a-73c7c20cdded', 'f3ed7281-3f05-5a6b-976b-7e78f429fb5f', 'Seasonic FOCUS GX-750', 750, 'ATX', '80 PLUS Gold', 'https://seasonic.com/focus-gx/', ''),
    ('dff3b977-970e-5256-b704-c0208e174ecf', 'f3ed7281-3f05-5a6b-976b-7e78f429fb5f', 'Corsair CV450', 450, 'ATX', '80 PLUS Bronze', 'https://www.corsair.com/ww/en/p/psu/cp-9020209-na/cv-series-cv450-450-watt-80-plus-bronze-certified-psu-cp-9020209-na', ''),
    ('0662738d-7d20-510f-9808-ae623f391222', 'f3ed7281-3f05-5a6b-976b-7e78f429fb5f', 'Seasonic FOCUS GX-1000', 1000, 'ATX', '80 PLUS Gold', 'https://seasonic.com/focus-gx/', '');

INSERT INTO pc_cases (id, category_id, name, supported_motherboard_formats, max_gpu_length_mm, max_cooler_height_mm, source_url, spec_note) VALUES
    ('ceff7290-2b36-532a-82fc-5c040e5f4713', '71f5cbf4-aff5-53ce-93ac-21f115d9017a', 'Fractal Design Meshify 2 Lite', ARRAY['E-ATX', 'ATX', 'Micro-ATX', 'Mini-ITX'], 451, 185, 'https://www.fractal-design.com/app/uploads/2022/05/Meshify-2-Lite-Manual.pdf', 'Длина GPU указана с установленным передним вентилятором.'),
    ('7fbcbc7b-5d99-5e8a-b352-4372b1a82578', '71f5cbf4-aff5-53ce-93ac-21f115d9017a', 'Fractal Design Pop Mini Air', ARRAY['Micro-ATX', 'Mini-ITX'], 365, 170, 'https://www.fractal-design.com/ja/products/cases/pop-series/pop-mini-air/pop-mini-air-rgb-black-tg-clear-tint/', ''),
    ('c988e500-020d-5ffd-b9a1-db8f75eb3f23', '71f5cbf4-aff5-53ce-93ac-21f115d9017a', 'Fractal Design North TG', ARRAY['ATX', 'Micro-ATX', 'Mini-ITX'], 355, 170, 'https://www.fractal-design.com/app/uploads/2022/12/North-Manual-V1.2.pdf', 'Пределы для воздушного охлаждения без переднего радиатора.');

INSERT INTO coolers (id, category_id, name, max_tdp_dissipation, height_mm, supported_sockets, source_url, spec_note) VALUES
    ('0ad31dc7-d5f0-5ee7-8e9a-9ce713dbf9ec', '369d1486-81a7-51ed-ade2-a9b48b15a233', 'DeepCool AK400', 220, 155, ARRAY['AM5', 'AM4', 'LGA1851', 'LGA1700', 'LGA1200', 'LGA1151', 'LGA1150', 'LGA1155'], 'https://www.deepcool.com/products/Cooling/cpuaircoolers/AK400-Performance-CPU-Cooler-1851-1700-AM5/2024/15222.shtml', ''),
    ('a96718f8-86e2-5bc3-bac8-146b4f70536b', '369d1486-81a7-51ed-ade2-a9b48b15a233', 'DeepCool AG400', 220, 150, ARRAY['AM5', 'AM4', 'LGA1700', 'LGA1200', 'LGA1151', 'LGA1150', 'LGA1155'], 'https://www.deepcool.com/products/Cooling/cpuaircoolers/GAMMAXX-AG400-Single-Tower-CPU-Cooler-1700-AM5/2022/15898.shtml', ''),
    ('4e74927f-e143-5755-95f0-c53efd453f5a', '369d1486-81a7-51ed-ade2-a9b48b15a233', 'DeepCool AK620', 260, 160, ARRAY['AM5', 'AM4', 'LGA2066', 'LGA2011-v3', 'LGA2011', 'LGA1700', 'LGA1200', 'LGA1151', 'LGA1150', 'LGA1155'], 'https://www.deepcool.com/products/Cooling/cpuaircoolers/AK620-High-Performance-CPU-Cooler-1700-AM5/2021/13067.shtml', '');

COMMIT;
