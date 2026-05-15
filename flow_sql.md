-- ૧. યુઝર્સ ટેબલ (ફાયરબેઝ સાથે સિંક કરવા)
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    firebase_uid VARCHAR(100) UNIQUE NOT NULL,
    name VARCHAR(100),
    email VARCHAR(100),
    role VARCHAR(20) DEFAULT 'user',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ૨. એટેન્ડન્સ ટેબલ
CREATE TABLE attendance (
    id INT AUTO_INCREMENT PRIMARY KEY,
    firebase_uid VARCHAR(100),
    clock_in DATETIME,
    clock_out DATETIME,
    lat DOUBLE,
    lng DOUBLE,
    total_hours VARCHAR(20),
    date DATE,
    FOREIGN KEY (firebase_uid) REFERENCES users(firebase_uid)
);

3. leave 
CREATE TABLE leaves (
id INT AUTO_INCREMENT PRIMARY KEY,
firebase_uid VARCHAR(255) NOT NULL,
leave_type ENUM('Sick', 'Casual', 'PL', 'Maternity', 'Other') NOT NULL,
start_date DATE NOT NULL,
end_date DATE NOT NULL,
reason TEXT NOT NULL,
status ENUM('Pending', 'Approved', 'Rejected') DEFAULT 'Pending',
created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

