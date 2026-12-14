# `DELETE ADJACENT DUPLICATES … COMPARING table_line` fails with a TypeError

**Component:** `@abaplint/runtime` · **Versions:** 2.15.1 and 2.15.2 (`@abaplint/transpiler-cli` of the same
version), source commit [`99b53378`](https://github.com/abaplint/transpiler/commit/99b53378); the code is unchanged on
`main` at [`bb1f2b90`](https://github.com/abaplint/transpiler/commit/bb1f2b90).

**Issue:** [abaplint/transpiler#2362](https://github.com/abaplint/transpiler/issues/2362) · **Pull request:**
[abaplint/transpiler#2363](https://github.com/abaplint/transpiler/pull/2363)

## Summary

`DELETE ADJACENT DUPLICATES FROM itab COMPARING table_line` throws
`TypeError: Cannot read properties of undefined (reading 'get')` for any row type. On an SAP system,
`table_line` compares the whole row (also for elementary row types such as `TABLE OF i`).

## Reproduce

```sh
npm ci
npm test        # exits 1 while the bug is present
```

[`src/zcl_ki4_repro.clas.abap`](src/zcl_ki4_repro.clas.abap):

```abap
DATA(lt_values) = VALUE ty_integers( ( 1 ) ( 1 ) ( 2 ) ( 3 ) ( 3 ) ).
DELETE ADJACENT DUPLICATES FROM lt_values COMPARING table_line.
```

| Case | Expected (SAP) | Actual |
|---|---|---|
| `TABLE OF i`, `( 1 1 2 3 3 )` | `sy-subrc = 0`, 3 lines | `TypeError: Cannot read properties of undefined (reading 'get')` |
| structured rows, two identical rows | `sy-subrc = 0`, 2 lines | same TypeError |

Reference: [ABAP keyword documentation, `DELETE ADJACENT DUPLICATES`](https://help.sap.com/doc/abapdocu_latest_index_htm/latest/en-US/index.htm?file=abapdelete_duplicates.htm).

## Root cause

[`packages/runtime/src/statements/delete_internal.ts`, lines 84–85](https://github.com/abaplint/transpiler/blob/99b53378/packages/runtime/src/statements/delete_internal.ts#L84-L85):

```ts
for (const compareField of options.comparing) {
  match = eq(prev.get()[compareField], i.get()[compareField]);
```

The transpiler passes `comparing: ['table_line']`. For an elementary row, `prev.get()` is the value itself
(a number or string), for a structured row it is the component map; in both cases `['table_line']` is
`undefined`, and `eq( )` dereferences it. `SORT … BY table_line` and `READ TABLE … WITH KEY table_line`
already treat the pseudo component specially; `DELETE ADJACENT` does not.

## Fix

[`fix/0001-DELETE-ADJACENT-DUPLICATES-COMPARING-table_line-comp.patch`](fix/) (`git am` on
`abaplint/transpiler` at `99b53378`; also applies cleanly to `bb1f2b90`) resolves `table_line` to the whole row; the same change is proposed in
[#2363](https://github.com/abaplint/transpiler/pull/2363):

```ts
function comparedValue(row: any, field: string): any {
  return field.toLowerCase() === "table_line" ? row : row.get()[field];
}
```

It adds three tests to `test/statements/delete_internal.ts` (elementary rows, nothing to delete with
`sy-subrc = 4`, structured rows). All tests of `delete_internal`, `contains`, `matches` and `cond` pass
(79 passing). The full test suite has the same failures before and after the change (296, all in tests that need a database or network in the local environment).

To check the same change against the published package:

```sh
npm run verify-fix   # applies patches/*.patch to node_modules, runs the reproduction, reverts the patch
```

## Workaround

Without the fix, compare explicitly, e.g. `SORT itab. DELETE ADJACENT DUPLICATES FROM itab.` for tables
whose primary key is the whole row, or loop and compare manually.
