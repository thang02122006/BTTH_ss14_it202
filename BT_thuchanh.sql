DROP DATABASE IF EXISTS RikkeiClinicDB;
CREATE DATABASE RikkeiClinicDB;
USE RikkeiClinicDB;


-- Bảng bệnh nhân
CREATE TABLE Patients (
    patient_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) UNIQUE NOT NULL,
    date_of_birth DATE
);

-- Bảng nhân viên
CREATE TABLE Employees (
    employee_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    position VARCHAR(50) NOT NULL,
    salary DECIMAL(18,2) NOT NULL
);

-- Bảng khoa
CREATE TABLE Departments (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(100) NOT NULL
);

-- Bảng giường bệnh
CREATE TABLE Beds (
    bed_id INT PRIMARY KEY,
    dept_id INT NOT NULL,
    patient_id INT DEFAULT NULL,
    FOREIGN KEY (dept_id) REFERENCES Departments(dept_id),
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);

-- Bảng lịch khám
CREATE TABLE Appointments (
    appointment_id INT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    appointment_date DATETIME NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES Employees(employee_id)
);

-- Bảng kho vật tư
CREATE TABLE Inventory (
    item_id INT PRIMARY KEY,
    item_name VARCHAR(100) NOT NULL,
    stock_quantity INT NOT NULL DEFAULT 0
);

-- Bảng thuốc
CREATE TABLE Medicines (
    medicine_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    price DECIMAL(18,2) NOT NULL,
    stock INT NOT NULL DEFAULT 0
);

-- Bảng công nợ
CREATE TABLE Patient_Invoices (
    patient_id INT PRIMARY KEY,
    total_due DECIMAL(18,2) NOT NULL DEFAULT 0,
    last_updated DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);

-- Bảng sản phẩm
CREATE TABLE Products (
    product_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    price DECIMAL(18,2) NOT NULL,
    stock INT NOT NULL DEFAULT 0
);

-- Bảng dịch vụ
CREATE TABLE Services (
    service_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    price DECIMAL(18,2) NOT NULL
);

-- Bảng ví điện tử
CREATE TABLE Wallets (
    patient_id INT PRIMARY KEY,
    balance DECIMAL(18,2) NOT NULL DEFAULT 0,
    status VARCHAR(20) NOT NULL DEFAULT 'Active',
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);

-- Bảng lịch sử sử dụng dịch vụ
CREATE TABLE Service_Usages (
    usage_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    service_id INT NOT NULL,
    actual_price DECIMAL(18,2) DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id),
    FOREIGN KEY (service_id) REFERENCES Services(service_id)
);


-- Patients
INSERT INTO Patients VALUES
(1, 'Nguyen Van An', '0901111222', '1990-05-15'),
(2, 'Tran Thi Binh', '0912222333', '1985-08-20'),
(3, 'Le Hoang Cuong', '0923333444', '2000-12-01');

-- Employees
INSERT INTO Employees VALUES
(101, 'Dr. Hoang Minh', 'Doctor', 20000.00),
(102, 'Dr. Lan Anh', 'Doctor', 25000.00),
(103, 'Nurse Thu Ha', 'Nurse', 12000.00);

-- Departments
INSERT INTO Departments VALUES
(1, 'Khoa Ngoai'),
(2, 'Khoa Noi'),
(3, 'Khoa ICU');

-- Beds
INSERT INTO Beds VALUES
(101, 1, 1),
(201, 2, NULL),
(301, 3, 2);

-- Appointments
INSERT INTO Appointments VALUES
(104, 1, 101, '2026-06-10 08:30:00', 'Pending'),
(105, 2, 102, '2026-05-01 09:00:00', 'Completed'),
(106, 3, 101, '2026-05-02 10:00:00', 'Cancelled');

-- Inventory
INSERT INTO Inventory VALUES
(10, 'Khau trang y te N95', 1000),
(11, 'Gang tay vo trung', 500),
(12, 'Dung dich sat khuan', 200);

-- Medicines
INSERT INTO Medicines VALUES
(1, 'Amoxicillin 500mg', 15000, 100),
(2, 'Panadol Extra', 5000, 5);

-- Patient invoices
INSERT INTO Patient_Invoices(patient_id, total_due) VALUES
(1, 1500000.00),
(2, 0),
(3, 0);

-- Products
INSERT INTO Products(name, price, stock) VALUES
('May do huyet ap Omron', 850000.00, 20),
('May do duong huyet', 450000.00, 15);

-- Services
INSERT INTO Services VALUES
(1, 'Sieu am o bung', 200000.00),
(2, 'Xet nghiem mau', 150000.00),
(3, 'Chup X-Quang', 250000.00);

-- Wallets
INSERT INTO Wallets VALUES
(1, 500000.00, 'Active'),
(2, 50000.00, 'Active'),
(3, 1000000.00, 'Inactive');

DROP PROCEDURE IF EXISTS ProcessEquipmentPurchase;
DELIMITER //
CREATE PROCEDURE ProcessEquipmentPurchase(
    IN p_patient_id INT,
    IN p_product_id INT,
    IN p_quantity INT
)
BEGIN
    -- Khai báo biến
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(18,2);
    DECLARE v_total DECIMAL(18,2);
    DECLARE v_balance DECIMAL(18,2);
    DECLARE v_status VARCHAR(20);
    -- Bắt lỗi SQL
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'Thất bại: Có lỗi hệ thống xảy ra' AS message;
    END;
    -- Bắt đầu transaction
    START TRANSACTION;
    -- Lấy thông tin sản phẩm
    SELECT stock, price
    INTO v_stock, v_price
    FROM Products
    WHERE product_id = p_product_id;
    -- Kiểm tra tồn kho
    IF v_stock < p_quantity THEN
        ROLLBACK;
        SELECT 'Thất bại: Kho không đủ sản phẩm' AS message;
    ELSE
        -- Tính tổng tiền
        SET v_total = v_price * p_quantity;
        -- Lấy thông tin ví
        SELECT balance, status
        INTO v_balance, v_status
        FROM Wallets
        WHERE patient_id = p_patient_id;
        -- Kiểm tra ví khóa
        IF v_status = 'Inactive' THEN
            ROLLBACK;
            SELECT 'Thất bại: Ví đang bị khóa' AS message;
        -- Kiểm tra số dư
        ELSEIF v_balance < v_total THEN
            ROLLBACK;
            SELECT 'Thất bại: Số dư ví không đủ' AS message;
        ELSE
            -- Trừ tồn kho
            UPDATE Products
            SET stock = stock - p_quantity
            WHERE product_id = p_product_id;
            -- Trừ tiền ví
            UPDATE Wallets
            SET balance = balance - v_total
            WHERE patient_id = p_patient_id;
            -- Lưu giao dịch
            COMMIT;
            SELECT 'Thành công: Đã xử lý đơn hàng' AS message;
        END IF;
    END IF;
END //

DELIMITER ;

-- CASE 1: MUA HỢP LỆ
-- Patient 1 có 500000
-- Mua sản phẩm 2 giá 450000
CALL ProcessEquipmentPurchase(1, 2, 1);

-- CASE 2: OUT OF STOCK
-- Sản phẩm 2 chỉ còn 15
-- Mua 100 cái
CALL ProcessEquipmentPurchase(1, 2, 100);

-- CASE 3: KHÔNG ĐỦ TIỀN
-- Patient 2 chỉ có 50000
CALL ProcessEquipmentPurchase(2, 1, 1);

-- CASE 4: VÍ BỊ KHÓA
-- Patient 3 có ví Inactive
CALL ProcessEquipmentPurchase(3, 2, 1);

-- 5. KIỂM TRA DỮ LIỆU SAU KHI TEST

SELECT * FROM Products;
SELECT * FROM Wallets;