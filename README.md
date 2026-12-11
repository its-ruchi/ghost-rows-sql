# Ghost Rows: How Core SQL Concepts Quietly Corrupt Your Results

All the SQL from my blog post for the Imarticus Data Science Blogathon, by Ruchi Bhilare.

Read the blog on Medium: https://medium.com/@bhilareruchi

## The four ghosts

Each query below runs without an error, but gives the wrong answer. The file has the wrong version and the fixed version of each one.

| # | Ghost | What SQL said | The real answer |
|---|---|---|---|
| 1 | A JOIN that counts money twice | R$20,308,134.71 revenue | R$15,846,280.17 |
| 2 | A LEFT JOIN undone by WHERE | 0 products unsold in 2018 | 12,456 products |
| 3 | NOT IN with an empty (NULL) value | 0 categories with no 2018 sales | 1 category (security_and_services) |
| 4 | Counting with empty delivery dates | 92.13% delivered on time | 89.15% delivered on time |

## How to run it

1. Download the free Olist dataset from Kaggle: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce (the same CSV files are also at https://github.com/olist/work-at-olist-data).
2. Load these CSV files as tables: `orders`, `order_items`, `order_payments`, `products`, and `category_translation` (from `product_category_name_translation.csv`).
3. Open `ghost_rows_queries.sql` and run the queries one by one.

I ran the queries in SQLite. They use standard SQL, so they should work in MySQL 8 and PostgreSQL with little or no change.
