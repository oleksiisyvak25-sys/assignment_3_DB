I completed this assignment by breaking it down into sections labeled with comments so it would be clearer which tasks had been completed.

Answers to questions:
1. Functions in PostgreSQL focus on computing and transforming data and must always return a value using the `RETURN` statement. Procedures are designed for executing a series of commands, do not return a value, and are invoked using the `CALL` statement. Additionally, procedures support transaction control statements like `COMMIT` or `ROLLBACK`, which cannot be executed inside a function.

2. No, a trigger cannot be executed manually because it is completely managed by the database management system. It is tied to a specific table event, such as `INSERT`, `UPDATE`, or `DELETE`, and fires automatically when that event occurs. To run the same business logic manually, you would have to execute the underlying trigger function directly with custom parameters.

3. Storing business logic inside the database reduces network traffic by processing data directly on the database server and ensures absolute data consistency across multiple client applications. However, it makes scaling much harder because database CPU cycles are significantly more expensive than application server cycles. It also introduces complexities in version control, automated testing, and debugging compared to code-managed business logic.





Task 3 answer:
PostgreSQL executes this query by first locating the row in the order_items table where order_id = 1. Since order_id is a foreign key, the database engine utilizes an Index Scan or Bitmap Index Scan on the corresponding index to filter these rows quickly, avoiding a costly Sequential Scan. After retrieving the matching items, PostgreSQL performs a Nested Loop or Hash Join operation to connect them with the products table using the primary key product_id. Finally, it fetches the product names and computes the calculated item_total directly in memory during the scan.
