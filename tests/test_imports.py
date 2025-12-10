def test_import_pandas_and_sklearn():
    import importlib
    pandas = importlib.import_module('pandas')
    sklearn = importlib.import_module('sklearn')
    assert pandas is not None
    assert sklearn is not None
