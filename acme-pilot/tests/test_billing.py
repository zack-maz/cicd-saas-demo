from src.server import round_invoice


def test_rounds_half_up():
    assert round_invoice(1000, 1.0005) == 1001


def test_identity():
    assert round_invoice(1234, 1.0) == 1234
