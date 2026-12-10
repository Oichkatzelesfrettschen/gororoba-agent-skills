"""Template of an exact record producer: zero divisors of two-term sums in Cayley-Dickson dimensions 8 and 16.

Claim. With the doubling (a, b)(c, d) = (ac - conj(d) b, da + b conj(c)) and L_y the matrix of left
multiplication, every sum e_i + e_j of two imaginary basis units of dimension 8 has nullity 0, and among the 105
such sums of dimension 16 exactly 42 have nullity 4 and 63 have nullity 0; the 42 pair an index below 8 with an
index above 8 that differs from it by more than the bit 8.

Arithmetic. Python integers and fraction-free elimination; no float and no random draw enters. Each dimension's
pair list is one independent item, mapped through a spawn process pool in input order.

    python3 -B -W error record_template.py --out record.json
    python3 -B -W error record_template.py --check record.json
    python3 -B -W error record_template.py --self-test
"""

from __future__ import annotations

import argparse
import hashlib
import json
from collections import Counter
from collections.abc import Callable, Sequence
from concurrent.futures import ProcessPoolExecutor
from itertools import combinations
from multiprocessing import get_context
from pathlib import Path
from typing import Any

DIMENSIONS: tuple[int, ...] = (8, 16)
Product = Callable[[list[int], list[int]], list[int]]


def require(condition: bool, message: str) -> None:
    """Raise on a failed check; an assert statement disappears under python -O."""
    if not condition:
        raise ValueError(message)


def conjugate(a: list[int]) -> list[int]:
    return [a[0], *(-value for value in a[1:])]


def multiply(a: list[int], b: list[int]) -> list[int]:
    """(a, b)(c, d) = (ac - conj(d) b, da + b conj(c)), down to the integers."""
    if len(a) == 1:
        return [a[0] * b[0]]
    half = len(a) // 2
    a_low, a_high, b_low, b_high = a[:half], a[half:], b[:half], b[half:]
    first = [x - y for x, y in zip(multiply(a_low, b_low), multiply(conjugate(b_high), a_high), strict=True)]
    second = [x + y for x, y in zip(multiply(b_high, a_low), multiply(a_high, conjugate(b_low)), strict=True)]
    return first + second


def multiply_wrong_sign(a: list[int], b: list[int]) -> list[int]:
    """The mutant of the self-test: the first component with the wrong sign."""
    if len(a) == 1:
        return [a[0] * b[0]]
    half = len(a) // 2
    a_low, a_high, b_low, b_high = a[:half], a[half:], b[:half], b[half:]
    first = [
        x + y
        for x, y in zip(multiply_wrong_sign(a_low, b_low), multiply_wrong_sign(conjugate(b_high), a_high), strict=True)
    ]
    second = [
        x + y
        for x, y in zip(multiply_wrong_sign(b_high, a_low), multiply_wrong_sign(a_high, conjugate(b_low)), strict=True)
    ]
    return first + second


def unit(dimension: int, index: int) -> list[int]:
    return [int(position == index) for position in range(dimension)]


def left_matrix(vector: list[int], product: Product = multiply) -> list[list[int]]:
    """Column q is the product of the vector with e_q."""
    dimension = len(vector)
    columns = [product(vector, unit(dimension, q)) for q in range(dimension)]
    return [[columns[q][row] for q in range(dimension)] for row in range(dimension)]


def rank(matrix: list[list[int]]) -> int:
    """Rank over Q by fraction-free elimination on integers; every division is exact."""
    rows = [list(row) for row in matrix]
    pivot_row = 0
    previous = 1
    for column in range(len(rows[0]) if rows else 0):
        found = next((r for r in range(pivot_row, len(rows)) if rows[r][column]), None)
        if found is None:
            continue
        rows[pivot_row], rows[found] = rows[found], rows[pivot_row]
        pivot = rows[pivot_row][column]
        for r in range(pivot_row + 1, len(rows)):
            factor = rows[r][column]
            rows[r] = [(pivot * x - factor * y) // previous for x, y in zip(rows[r], rows[pivot_row], strict=True)]
        previous = pivot
        pivot_row += 1
        if pivot_row == len(rows):
            break
    return pivot_row


def pair_nullity(dimension: int, i: int, j: int, product: Product = multiply) -> int:
    vector = [x + y for x, y in zip(unit(dimension, i), unit(dimension, j), strict=True)]
    return dimension - rank(left_matrix(vector, product))


def dimension_item(dimension: int) -> dict[str, Any]:
    """One independent item: module-level and picklable, so the pool can map it and a test can import it."""
    nullities = {(i, j): pair_nullity(dimension, i, j) for i, j in combinations(range(1, dimension), 2)}
    singular = sorted(pair for pair, value in nullities.items() if value)
    return {
        "dimension": dimension,
        "pairs": len(nullities),
        "nullity_histogram": {str(key): count for key, count in sorted(Counter(nullities.values()).items())},
        "singular_pairs": [list(pair) for pair in singular],
    }


def ordered_map(function: Callable[[int], dict[str, Any]], items: Sequence[int]) -> list[dict[str, Any]]:
    """Process pool started with spawn; map returns results in input order, as the serial loop would."""
    with ProcessPoolExecutor(max_workers=len(items), mp_context=get_context("spawn")) as pool:
        return list(pool.map(function, items))


def validate(result: dict[str, Any]) -> None:
    """One require for every sentence of the claim; nothing is written before this returns."""
    by_dimension = {row["dimension"]: row for row in result["rows"]}
    require(by_dimension[8]["nullity_histogram"] == {"0": 21}, "dimension 8: all 21 sums are invertible")
    require(by_dimension[16]["pairs"] == 105, "dimension 16: 105 sums")
    require(by_dimension[16]["nullity_histogram"] == {"0": 63, "4": 42}, "dimension 16: 42 sums of nullity 4")
    for i, j in by_dimension[16]["singular_pairs"]:
        require(i < 8 < j and j != i + 8, "a singular sum pairs the two halves away from the bit 8")


def build_result() -> dict[str, Any]:
    result: dict[str, Any] = {"schema": "record-template/1", "rows": ordered_map(dimension_item, DIMENSIONS)}
    validate(result)
    return result


def self_test() -> None:
    """Each control pairs a property that holds on the record's input with a mutant on which it fails."""
    controls = 0

    def control(baseline: bool, mutant_fails: bool, name: str) -> None:
        nonlocal controls
        require(baseline, f"{name}: the property holds on the record's input")
        require(mutant_fails, f"{name}: the property fails on the mutant")
        controls += 1

    def unit_squares_to_minus_one(product: Product) -> bool:
        return product(unit(8, 1), unit(8, 1)) == [-1, 0, 0, 0, 0, 0, 0, 0]

    control(unit_squares_to_minus_one(multiply), not unit_squares_to_minus_one(multiply_wrong_sign), "doubling sign")
    control(pair_nullity(16, 1, 10) == 4, pair_nullity(16, 1, 2) != 4, "a zero divisor against an invertible sum")
    singular = [[1, 0], [2, 0]]
    control(rank([[1, 0], [0, 1]]) == 2, rank(singular) != 2, "rank of a singular matrix")
    print(f"self-test passed: {controls} controls")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--out", type=Path, help="write the record")
    mode.add_argument("--check", type=Path, help="recompute and compare with a written record")
    mode.add_argument("--self-test", action="store_true", help="run the paired controls")
    arguments = parser.parse_args()
    if arguments.self_test:
        self_test()
        return 0
    result = build_result()
    result["sources"] = {Path(__file__).name: hashlib.sha256(Path(__file__).read_bytes()).hexdigest()}
    text = json.dumps(result, indent=1, sort_keys=True, allow_nan=False) + "\n"
    if arguments.out:
        arguments.out.write_text(text, encoding="utf-8")
        return 0
    require(arguments.check.read_text(encoding="utf-8") == text, "the record differs from its recomputation")
    print("record matches its recomputation")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
