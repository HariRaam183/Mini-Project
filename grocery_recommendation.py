import pandas as pd
import numpy as np
from scipy.sparse import csr_matrix
from sklearn.metrics.pairwise import cosine_similarity
import tkinter as tk
from tkinter import ttk, messagebox

# -------------------------------------------------
# LOAD DATA
# -------------------------------------------------
order_prior = pd.read_csv("order_products__prior.csv")
order_train = pd.read_csv("order_products__train.csv")
orders = pd.read_csv("orders.csv")
products = pd.read_csv("products.csv")

order_products = pd.concat([order_prior, order_train], axis=0)
merged = orders.merge(order_products, on="order_id")

print("Data loaded")

# -------------------------------------------------
# PREPROCESS - CREATE SPARSE MATRIX
# -------------------------------------------------
merged["user_cat"] = merged["user_id"].astype("category").cat.codes
merged["product_cat"] = merged["product_id"].astype("category").cat.codes

rows = merged["user_cat"]
cols = merged["product_cat"]
data = np.ones(len(merged), dtype=np.int8)

sparse_matrix = csr_matrix((data, (rows, cols)))

print("Sparse matrix:", sparse_matrix.shape)

# Precompute norms, avoid zeros
product_norm = np.sqrt(sparse_matrix.power(2).sum(axis=0))
product_norm = np.array(product_norm)[0]
product_norm[product_norm == 0] = 1e-9  # prevent divide by zero

# Product ID maps
product_cat_to_real = dict(enumerate(merged["product_id"].astype("category").cat.categories))
product_names = products.set_index("product_id")["product_name"].to_dict()

# -------------------------------------------------
# SIMILARITY FUNCTION
# -------------------------------------------------
def compute_similarity(prod_idx):
    """Compute cosine similarity for a single product to all products."""
    col = sparse_matrix[:, prod_idx]
    sims = (sparse_matrix.T @ col).toarray().ravel()

    sims = sims / (product_norm[prod_idx] * product_norm)
    sims = np.nan_to_num(sims)  # remove NaN
    return sims

# -------------------------------------------------
# RECOMMENDATION FUNCTION
# -------------------------------------------------
def recommend_for_user(user_id, top_n=10):

    if user_id not in VALID_USERS:
        return ["Invalid User ID"]

    user_idx = merged[merged["user_id"] == user_id]["user_cat"].iloc[0] #gets user index
    purchased = sparse_matrix[user_idx].nonzero()[1]

    if len(purchased) == 0:
        return ["User has no purchase history"]

    scores = np.zeros(sparse_matrix.shape[1], dtype=np.float32)

    for p in purchased:
        scores += compute_similarity(p)

    scores[purchased] = -1  # do not recommend purchased items

    top_items = np.argsort(scores)[-top_n:][::-1]

    rec_names = []
    for idx in top_items:
        real_id = product_cat_to_real[idx]
        name = product_names.get(real_id, "Unknown Product")
        rec_names.append(name)

    return rec_names

# -------------------------------------------------
# VALID USER IDs (Auto-Detected)
# -------------------------------------------------
VALID_USERS = sorted(merged["user_id"].unique())

# -------------------------------------------------
# GUI CODE (Tkinter)
# -------------------------------------------------
def show_recommendations():
    try:
        user_id = int(user_dropdown.get())

        recs = recommend_for_user(user_id, top_n=10)

        result_box.delete(0, tk.END)
        for r in recs:
            result_box.insert(tk.END, r)

    except Exception as e:
        messagebox.showerror("Error", f"Something went wrong:\n{e}")

root = tk.Tk()
root.title("Online Grocery Recommendation System")
root.geometry("500x550")

title_label = tk.Label(root, text="Online Grocery Recommendation System", 
                       font=("Arial", 16, "bold"))
title_label.pack(pady=10)

# Dropdown for user IDs
user_label = tk.Label(root, text="Select User ID:", font=("Arial", 12))
user_label.pack()

user_dropdown = ttk.Combobox(root, values=VALID_USERS, font=("Arial", 12))
user_dropdown.pack(pady=5)
user_dropdown.current(0)

button = tk.Button(root, text="Get Recommendations", font=("Arial", 12), 
                   command=show_recommendations)
button.pack(pady=10)

result_label = tk.Label(root, text="Top 10 Recommendations:", font=("Arial", 12, "bold"))
result_label.pack()

result_box = tk.Listbox(root, width=50, height=12, font=("Arial", 12))
result_box.pack(pady=10)

root.mainloop()
