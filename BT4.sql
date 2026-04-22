/*
1. BỐI CẢNH
- Bảng: users (~2 triệu bản ghi)
- Cột phone đang là INT → bị mất số 0 đầu
- Yêu cầu: đổi sang VARCHAR(15) mà không làm sập hệ thống

2. VẤN ĐỀ
- ALTER TABLE trên bảng lớn có thể:
  + Lock toàn bộ bảng
  + Gây downtime
  + Không rollback được dễ dàng

3. GIẢI PHÁP
*/

/*
   GIẢI PHÁP 1: ALTER TRỰC TIẾP (KHÔNG KHUYẾN NGHỊ)
 */

-- Rủi ro cao: lock bảng lâu, downtime
ALTER TABLE users 
MODIFY phone VARCHAR(15);


/*
   GIẢI PHÁP 2: THÊM CỘT MỚI (KHUYẾN NGHỊ)
 */

/* Bước 1: Thêm cột mới (online, hạn chế lock) */
ALTER TABLE users 
ADD COLUMN phone_new VARCHAR(15),
ALGORITHM=INPLACE, LOCK=NONE;


/* Bước 2: Migrate dữ liệu */
UPDATE users 
SET phone_new = CAST(phone AS CHAR);


/* (Tối ưu production: chạy theo batch nếu bảng lớn)
UPDATE users 
SET phone_new = CAST(phone AS CHAR)
LIMIT 10000;
*/


/* Bước 3: Xóa cột cũ và đổi tên cột */
ALTER TABLE users 
DROP COLUMN phone,
CHANGE phone_new phone VARCHAR(15),
ALGORITHM=INPLACE, LOCK=NONE;


/* 
   SO SÁNH TRADE-OFF
 */

/*
| Tiêu chí        | ALTER trực tiếp | Thêm cột mới |
|----------------|----------------|-------------|
| Độ an toàn     | Thấp           | Cao         |
| Downtime       | Cao            | Thấp        |
| Lock bảng      | Dài            | Ngắn        |
| Rollback       | Khó            | Dễ          |
| Production     | Không nên      | Nên dùng    |
*/


/* KẾT LUẬN */

-- Chọn giải pháp 2 vì:
-- + An toàn cho hệ thống đang chạy
-- + Giảm downtime
-- + Có thể rollback
-- + Phù hợp production


/*
   LƯU Ý THỰC TẾ
*/

-- 1. Backup trước khi chạy
-- 2. Test trên staging
-- 3. Chạy giờ thấp điểm
-- 4. Monitor trong quá trình migrate
-- 5. Có thể dùng tool:
--    - pt-online-schema-change
--    - gh-ost

/*Hết*/