

CREATE DATABASE library_project_2 ;

USE library_project_2 ;

DROP TABLE IF EXISTS branch ;
CREATE TABLE branch (
    branch_id VARCHAR(10) PRIMARY KEY,
    manager_id VARCHAR(10),
    branch_address VARCHAR(30),
    contact_no VARCHAR(15)
); 


drop table if exists employees ;
CREATE TABLE employees (
    emp_id VARCHAR(10) PRIMARY KEY,
    emp_name VARCHAR(20),
    position VARCHAR(10),
    salary DECIMAL(10 , 2 ),
    branch_id VARCHAR(10),
    FOREIGN KEY (branch_id)
        REFERENCES branch (branch_id)
);

drop table if exists members ;
create table members (
    member_id VARCHAR(10) PRIMARY KEY,
    member_name VARCHAR(10),
    member_address VARCHAR(10),
    reg_date DATE
    );



drop table if exists books ;
create table books 
(
isbn varchar (50) primary key ,
book_title varchar (80) ,
category	varchar (20) ,
rental_price decimal (10,2),
status	varchar (30) ,
author	varchar (30) ,
publisher varchar (30) 
);

drop table if exists issued_status ;
CREATE TABLE issued_status (
    issued_id VARCHAR(30),
    issued_member_id VARCHAR(30),
    issued_book_name VARCHAR(80),
    issued_date DATE,
    issued_book_isbn VARCHAR(80),
    issued_emp_id VARCHAR(20),
    FOREIGN KEY (issued_member_id)
        REFERENCES members (member_id),
    FOREIGN KEY (issued_emp_id)
        REFERENCES employees (emp_id),
    FOREIGN KEY (issued_book_isbn)
        REFERENCES books (isbn)
);

drop table if exists return_status ;
CREATE TABLE return_status (
    return_id VARCHAR(30) PRIMARY KEY,
    issued_id VARCHAR(30),
    return_book_name VARCHAR(30),
    return_date DATE,
    return_book_isbn VARCHAR(30),
    FOREIGN KEY (return_book_isbn)
     REFERENCES books (isbn) );
    
   ALTER TABLE issued_status
ADD PRIMARY KEY (issued_id);
   
   ALTER TABLE return_status
ADD CONSTRAINT fk_return_issued
FOREIGN KEY (issued_id) 
REFERENCES issued_status(issued_id)
ON DELETE CASCADE 
ON UPDATE CASCADE; 
 


											## CRUD Operations ##
                                            
 ##new book record##                                           
insert into books ( isbn , book_title , category , rental_price , status , author , publisher ) 
values ('978-1-60129-456-2' , 'To Kill a Mockingbird' , 'Classic' , 6.00 , 'yes' , 'Harper Lee' , 'J.B. Lippincott & co.');


##Update Member address## 
UPDATE members 
SET 
    member_address = '125 oak st'
WHERE
    member_id = 'c103';  


##delete a record ##
DELETE FROM issued_status 
WHERE
    issued_id = 'IS121';  


##all books issued by specific employee##
SELECT 
    issued_book_name
FROM
    issued_status 
WHERE
    issued_emp_id = 'E101' ;
    
 ## members who issued more than one book ## 
SELECT 
    issued_member_id, COUNT(*) AS 'no of books'
FROM
    issued_status
GROUP BY issued_member_id
HAVING COUNT(*) > 1;


										## CTAS create table as select ##
                                        
CREATE TABLE book_issued_cnt AS SELECT b.isbn, b.book_title, COUNT(ist.issued_id) AS issue_count FROM
    issued_status ist
        JOIN
    books b ON ist.issued_book_isbn = b.isbn
GROUP BY b.isbn , b.book_title; 

SELECT 
    *
FROM
    book_issued_cnt ;
                                       
                                       
										## Data Analysis and findings ##
  ## 1. all books in specific category##
 SELECT 
    book_title AS 'History books'
FROM
    books
WHERE
    category = 'history'; 
    
 ## 2.total rental income for each category ## 
SELECT 
    category, SUM(rental_price) AS ' total income '
FROM
    books
GROUP BY category;
 
 
 ## Members who registered in the last 3 years ##
 
SELECT 
    member_name
FROM
    members
WHERE
    reg_date >= CURRENT_DATE - INTERVAL 1059 DAY; 

## employees and their branches## 
SELECT 
    e.emp_name,
    e.position,
    e.salary,
    b.manager_id,
    b.branch_address,
    b.contact_no
FROM
    employees e
        JOIN
    branch b ON e.branch_id = b.branch_id; 

##expensive books table##
CREATE TABLE expensive_books AS SELECT * FROM
    books
WHERE
    rental_price > 7.00;

SELECT 
    *
FROM
    expensive_books;  
    
    
##books not yet returned##
SELECT 
    *
FROM
    issued_status AS ist
        LEFT JOIN
    return_status AS rs ON rs.issued_id = ist.issued_id
WHERE
    rs.return_id IS NULL; 
    
											##Advanced Operations##    

##Members with overdue books##

SELECT 
    ist.issued_member_id,
    m.member_name,
    b.book_title,
    ist.issued_date,
    rs.return_date,
    CURRENT_DATE - ist.issued_date AS over_due_days
FROM
    issued_status ist
        JOIN
    members m ON ist.issued_member_id = m.member_id
        JOIN
    books b ON ist.issued_book_isbn = b.isbn
        LEFT JOIN
    return_status rs ON rs.issued_id = ist.issued_id
WHERE
    rs.return_date IS NULL
        AND (CURRENT_DATE - ist.issued_date) > 30
ORDER BY issued_member_id ;
                                         

##Update book status on return##                                            
DELIMITER //

CREATE PROCEDURE add_return_records(
    IN p_return_id VARCHAR(10),
    IN p_issued_id VARCHAR(10),
    IN return_book_isbn VARCHAR(10)
)
BEGIN

    DECLARE v_isbn VARCHAR(50);
    DECLARE v_book_name VARCHAR(80);

    -- inserting into return_status
    INSERT INTO return_status(return_id, issued_id, return_date, return_book_isbn)
    VALUES (p_return_id, p_issued_id, CURRENT_DATE(), return_book_isbn);
    -- getting book details
    SELECT issued_book_isbn, issued_book_name
    INTO v_isbn, v_book_name
    FROM issued_status
    WHERE issued_id = p_issued_id
    LIMIT 1;

    -- updating book status
    UPDATE books
    SET status = 'yes'
    WHERE isbn = v_isbn;

    -- message instead of RAISE NOTICE
    SELECT CONCAT('Thank you for returning the book: ', v_book_name) AS message;

END //

DELIMITER ;

CALL add_return_records('RS138', 'IS135','Good'); 



##Branch Performance Reports##


SELECT 
    br.branch_id,
    e.emp_name AS 'manager name ',
    COUNT(DISTINCT ist.issued_id) AS 'no of issued books',
    COUNT(DISTINCT rs.return_id) AS 'returned books',
    SUM(COALESCE(b.rental_price, 0)) AS 'total revenue'
FROM
    issued_status ist
        LEFT JOIN
    return_status rs ON rs.issued_id = ist.issued_id
        JOIN
    employees e ON e.emp_id = ist.issued_emp_id
        JOIN
    branch br ON br.branch_id = e.branch_id
        LEFT JOIN
    books b ON b.isbn = ist.issued_book_isbn
GROUP BY br.branch_id , e.emp_name; 

## Table of Active Members ##
CREATE TABLE active_members AS
SELECT *
FROM members
WHERE member_id IN (
        SELECT issued_member_id
        FROM issued_status
        WHERE issued_date >= CURRENT_DATE - INTERVAL 12 MONTH
);

SELECT * FROM active_members ; 


##Employees with the Most Book Issues Processed##
SELECT 
    e.emp_name,
    b.*,
    COUNT(ist.issued_id) as no_book_issued
FROM issued_status as ist
JOIN
employees as e
ON e.emp_id = ist.issued_emp_id
JOIN
branch as b
ON e.branch_id = b.branch_id
GROUP BY 1, 2 ; 



											##END OF PROJECT##