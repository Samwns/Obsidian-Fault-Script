# Matriz de paridade: interpretador x nativo

Gerado por `tests/parity/run.sh` (fase F0 de `plans/INTERPRETADOR_PARIDADE.md`). Não edite à mão.

- Compilador: `ofs/dist/ofscc` (origem: padrão, sha256 be555ad46648) (`OFSCC_MODE=ir` + `clang` + `ofs/dist/magma.o` (origem: padrão, sha256 fb47d319dd92) x `OFSCC_MODE=run`), `OFS_STDLIB_PATH=ofs/stdlib`, `NO_COLOR=1`.
- Limites: `ulimit -v` 2 GB e `timeout 20s` por execução; cada modo roda num diretório limpo.
- Compara stdout, stderr normalizado, exit code e arquivos gerados no cwd.
- `erro esperado`: programas listados em `EXPECTED_ERR` (`run.sh`) devem falhar (rc ≠ 0) nos dois modos; fora do recurso x modo. Se só um modo falhar, é `difere`.

## Resumo

| Classe | Programas |
|---|---|
| igual | 134 |
| erro esperado | 57 |
| difere | 0 |
| só nativo | 0 |
| só interpretado | 0 |
| nenhum compila | 0 |
| pulado | 20 |
| **Total** | 211 |

## Recurso x modo

"Passa": nativo = compila, liga e termina sem estourar o tempo; interpretado = roda sem erro do interpretador (`Interpreter runtime error`, `undefined function`, erro de sintaxe). "Igual" = saída, exit code e arquivos idênticos nos dois modos. Um programa conta em todos os recursos que usa (heurística por regex no fonte); `pulado` não conta.

| Recurso | Programas | Nativo passa | Interpretado passa | Igual |
|---|---|---|---|---|
| aritmética e controle | 134 | 134/134 | 134/134 | 134/134 |
| strings | 53 | 53/53 | 53/53 | 53/53 |
| arrays | 41 | 41/41 | 41/41 | 41/41 |
| monolith/impl | 26 | 26/26 | 26/26 | 26/26 |
| namespaces | 10 | 10/10 | 10/10 | 10/10 |
| strata/match | 7 | 7/7 | 7/7 | 7/7 |
| `?`/outcome | 4 | 4/4 | 4/4 | 4/4 |
| `extern` libc / `rift vein` | 33 | 33/33 | 33/33 | 33/33 |
| ponteiros `*T` / `*p = v` | 33 | 33/33 | 33/33 | 33/33 |
| `fault_addr`/`fault_call` | 10 | 10/10 | 10/10 | 10/10 |
| `fracture`/`abyss`/`bedrock` | 46 | 46/46 | 46/46 | 46/46 |
| `quartz` (assembly inline, híbrido no run) | 6 | 6/6 | 6/6 | 6/6 |

## Por programa

| Programa | Classe | Nativo (rc) | Interp. (rc) | Primeira diferença / motivo |
|---|---|---|---|---|
| `ofs/examples/attach_file_demo.ofs` | igual | 0 | 0 |  |
| `ofs/examples/baremetal_minimal.ofs` | igual | 0 | 0 |  |
| `ofs/examples/bedrock_gateway.ofs` | igual | 0 | 0 |  |
| `ofs/examples/calculator.ofs` | igual | 0 | 0 |  |
| `ofs/examples/canvas_package_demo.ofs` | pulado | - | - | UI/janela/rede (check-ok) |
| `ofs/examples/canvas_window_demo.ofs` | pulado | - | - | UI/janela/rede (check-ok) |
| `ofs/examples/collections.ofs` | igual | 0 | 0 |  |
| `ofs/examples/extern_func.ofs` | igual | 0 | 0 |  |
| `ofs/examples/factorial.ofs` | igual | 0 | 0 |  |
| `ofs/examples/fizzbuzz.ofs` | igual | 0 | 0 |  |
| `ofs/examples/fmt.ofs` | igual | 0 | 0 |  |
| `ofs/examples/hello.ofs` | igual | 0 | 0 |  |
| `ofs/examples/hybrid_fault_console.ofs` | igual | 0 | 0 |  |
| `ofs/examples/magma_cast_demo.ofs` | igual | 0 | 0 |  |
| `ofs/examples/math_ops.ofs` | igual | 0 | 0 |  |
| `ofs/examples/monolith_advanced.ofs` | igual | 0 | 0 |  |
| `ofs/examples/native_site/build.ofs` | igual | 0 | 0 |  |
| `ofs/examples/oll/oll_window_app.ofs` | pulado | - | - | UI/janela/rede (check-ok) |
| `ofs/examples/packages_demo.ofs` | igual | 0 | 0 |  |
| `ofs/examples/pointers.ofs` | igual | 0 | 0 |  |
| `ofs/examples/recursion.ofs` | igual | 0 | 0 |  |
| `ofs/examples/refract_demo.ofs` | igual | 0 | 0 |  |
| `ofs/examples/refract_gif.ofs` | pulado | 124 | 124 | tempo (> 20s nos dois) |
| `ofs/examples/saudacao.ofs` | igual | 0 | 0 |  |
| `ofs/examples/showcase.ofs` | igual | 0 | 0 |  |
| `ofs/examples/small_ints.ofs` | igual | 0 | 0 |  |
| `ofs/examples/string_ops.ofs` | igual | 0 | 0 |  |
| `ofs/examples/structs.ofs` | igual | 0 | 0 |  |
| `ofs/examples/test_webserver_simple.ofs` | pulado | - | - | UI/janela/rede (check-ok) |
| `ofs/examples/type_cast.ofs` | igual | 0 | 0 |  |
| `ofs/examples/ui_window_demo.ofs` | pulado | - | - | UI/janela/rede (check-ok) |
| `ofs/examples/variables.ofs` | igual | 0 | 0 |  |
| `ofs/examples/vitrine/vitrine_magma.ofs` | igual | 0 | 0 |  |
| `ofs/examples/vitrine/vitrine.ofs` | igual | 0 | 0 |  |
| `ofs/examples/vitrine/vitrine_quartz.ofs` | igual | 0 | 0 |  |
| `ofs/examples/webserver_demo.ofs` | pulado | - | - | UI/janela/rede (check-ok) |
| `ofs/examples/webui_site.ofs` | pulado | - | - | UI/janela/rede (check-ok) |
| `ofs/examples/while_loop.ofs` | igual | 0 | 0 |  |
| `ofs/tests/fmt/cases/contratos.ofs` | igual | 0 | 0 |  |
| `ofs/tests/fmt/cases/estrato_claim.ofs` | igual | 0 | 0 |  |
| `ofs/tests/fmt/cases/geode.ofs` | igual | 0 | 0 |  |
| `ofs/tests/fmt/cases/hash_attach.ofs` | igual | 0 | 0 |  |
| `ofs/tests/fmt/cases/quartz.ofs` | igual | 0 | 0 |  |
| `ofs/tests/fossil/mundo.ofs` | pulado | - | - | stdin/rede (check-ok) |
| `ofs/tests/interpreter/01_arithmetic.ofs` | igual | 0 | 0 |  |
| `ofs/tests/interpreter/02_control_flow.ofs` | igual | 0 | 0 |  |
| `ofs/tests/interpreter/03_variables_scoping.ofs` | igual | 0 | 0 |  |
| `ofs/tests/interpreter/04_functions_recursion.ofs` | igual | 0 | 0 |  |
| `ofs/tests/interpreter/05_arrays.ofs` | igual | 0 | 0 |  |
| `ofs/tests/interpreter/06_structs_monolith.ofs` | igual | 0 | 0 |  |
| `ofs/tests/interpreter/07_pointers.ofs` | igual | 0 | 0 |  |
| `ofs/tests/interpreter/08_namespaces.ofs` | igual | 0 | 0 |  |
| `ofs/tests/interpreter/09_impl_methods.ofs` | igual | 0 | 0 |  |
| `ofs/tests/interpreter/10_geological_flow.ofs` | igual | 0 | 0 |  |
| `ofs/tests/interpreter/12_outcome_lode.ofs` | igual | 0 | 0 |  |
| `ofs/tests/interpreter/13_question_propagation.ofs` | igual | 0 | 0 |  |
| `ofs/tests/interpreter/crystallization_float_callback.ofs` | igual | 0 | 0 |  |
| `ofs/tests/interpreter/crystallization_osr.ofs` | igual | 0 | 0 |  |
| `ofs/tests/ofsdoc/sample.ofs` | pulado | - | - | precisa de arquivos fornecidos pelo teste do ofsdoc (ofs/tests/ofsdoc/run.sh) (check-falha) |
| `ofs/tests/regress/anchor_reserved_name.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/arena_err_escape.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/arena_err_kept_param.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/arena_err_return.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/arena_memory.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/array_elem_type.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/array_get_as_crystal.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/array_lit_infer.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/array_oob.ofs` | erro esperado | 1 | 1 | falha nos dois modos (nativo: rc=1, interp: rc=1) |
| `ofs/tests/regress/attach_dedup.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/attach_lib_path.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/attach_missing.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/basalt_reserved_name.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/bedrock_arena.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/bool_cast_stone.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/canvas_px32.ofs` | pulado | - | - | UI/janela/rede (check-ok) |
| `ofs/tests/regress/claim_err_caprock.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/claim_err_late.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/claim_err_missing.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/claim_err_unknown.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/claim_warn_default.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/compound_bit_assign.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/contract_assay.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/contract_err_bearing.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/contract_err_grain.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/contract_err_result.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/contract_fail_grain.ofs` | erro esperado | 1 | 1 | falha nos dois modos (nativo: rc=1, interp: rc=1) |
| `ofs/tests/regress/contract_fail_settle.ofs` | erro esperado | 1 | 1 | falha nos dois modos (nativo: rc=1, interp: rc=1) |
| `ofs/tests/regress/contract_ok.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/core_reserved_name.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/crystal_text.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/deref_cast_prec.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/fault_blocks.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/fault_err_call_fracture.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/fault_err_cast.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/fault_err_deref.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/fault_intrinsics.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/fault_volatile.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/fault_warn_default.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/ffi_addr_var.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/ffi_callback_crystal.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/ffi_callback_reentry.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/ffi_libc.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/ffi_missing_symbol.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/ffi_qsort_callback.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/ffi_runtime_native.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/ffi_struct.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/fog_reserved_name.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/generic_close_split.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/geode_c_runtime.ofs` | erro esperado | 1 | 1 | falha nos dois modos (nativo: rc=1, interp: rc=1) |
| `ofs/tests/regress/geode_err_break.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/geode_err_capture_assign.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/geode_err_c_capture.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/geode_values.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/global_init_expr.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/globals_before_decl.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/hash_attach.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/header_comment_slashstar.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/impl_method_call.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/index_assign.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/interp_memory.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/interp_runtime_error.ofs` | pulado | - | - | erro so do interpretador (regress/run.sh) (check-ok) |
| `ofs/tests/regress/keyword_aliases.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/keyword_quake.ofs` | igual | 1 | 1 |  |
| `ofs/tests/regress/leak_warn.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/magma/cast_basic.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/magma/cast_errors.ofs` | igual | 1 | 1 |  |
| `ofs/tests/regress/magma/cast_reload.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/magma_err_caprock.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/magma_err_claim.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/magma_err_crust.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/magma_err_vent_untyped.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/monolith_nested.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/neg_null_min.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/obsidian_default.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/ptr_widths.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/quartz_aarch64.ofs` | pulado | - | - | quartz requer AArch64 (check-ok) |
| `ofs/tests/regress/quartz_err_abyss.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/quartz_err_const.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/quartz_err_dest.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/quartz_err_memory_out.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/quartz_err_operand.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/quartz_err_syntax.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/quartz_hybrid_x86.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/quartz_main_x86.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/quartz_syscall_x86_linux.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/quartz_types_x86.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/quartz_x86.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/question_propagation.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/seal_defer.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/seal_reserved_name.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/seal_return_inside.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/semi_after_block.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/semi/semi_fix.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/short_circuit.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/shr_unsigned.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/str_alias.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/stratum_abyss.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/stratum_claims.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/stratum_err_crust_block.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/stratum_err_crust_claim.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/stratum_err_crust.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/strbuf_basic.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/str_char_at_1mb.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/syntax_err_attach.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/tremor_catch.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/tremor_uncaught.ofs` | erro esperado | 1 | 1 | falha nos dois modos (nativo: rc=1, interp: rc=1) |
| `ofs/tests/regress/type_err_bool_arith.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/type_err_crystal_mod.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/type_err_obsidian_mul.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/type_err_ptr_arith.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/type_numeric_mix.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/u64_unsigned.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/undefined_call_ns.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/undefined_call.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/undefined_ident.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/variant_echo.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/vein_type_edges.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/vein_type_err_arg.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/vein_type_err_arity.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/vein_type_err_cast.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/vein_type_err_ret.ofs` | erro esperado | - | 1 | falha nos dois modos (nativo: não compila, interp: rc=1) |
| `ofs/tests/regress/vein_type_null_call.ofs` | erro esperado | 1 | 1 | falha nos dois modos (nativo: rc=1, interp: rc=1) |
| `ofs/tests/regress/vein_type_qsort.ofs` | igual | 0 | 0 |  |
| `ofs/tests/regress/vein_type_values.ofs` | igual | 0 | 0 |  |
| `ofs/tests/release_windows_smoke.ofs` | pulado | - | - | UI/janela/rede (check-ok) |
| `ofs/tests/runtime/test_etch_crust.ofs` | igual | 0 | 0 |  |
| `ofs/tests/runtime/test_etch_input.ofs` | pulado | - | - | stdin/rede (check-ok) |
| `ofs/tests/runtime/test_fault_addr_qsort.ofs` | igual | 0 | 0 |  |
| `ofs/tests/runtime/test_magma_foundation.ofs` | igual | 0 | 0 |  |
| `ofs/tests/runtime/test_magma_full.ofs` | igual | 0 | 0 |  |
| `ofs/tests/runtime/test_magma_input.ofs` | pulado | - | - | stdin/rede (check-ok) |
| `ofs/tests/runtime/test_magma_matrix.ofs` | igual | 0 | 0 |  |
| `ofs/tests/runtime/test_magma_memory.ofs` | igual | 0 | 0 |  |
| `ofs/tests/runtime/test_magma_outlet.ofs` | pulado | - | - | stdin/rede (check-ok) |
| `ofs/tests/runtime/test_magma_prism.ofs` | igual | 0 | 0 |  |
| `ofs/tests/runtime/test_magma_pulse.ofs` | igual | 0 | 0 |  |
| `ofs/tests/runtime/test_magma_strings.ofs` | igual | 0 | 0 |  |
| `ofs/tests/selfhost_stdlib_smoke.ofs` | pulado | - | - | UI/janela/rede (check-ok) |
| `ofs/tests/stdlib/sort_basic.ofs` | igual | 0 | 0 |  |
| `ofs/tests/ui_stdlib_smoke.ofs` | pulado | - | - | UI/janela/rede (check-ok) |
| `ofs/tests/window_runtime_smoke.ofs` | pulado | - | - | UI/janela/rede (check-ok) |
| `tests/parity/cases/bedrock_block.ofs` | igual | 0 | 0 |  |
| `tests/parity/cases/fault_call_basic.ofs` | igual | 0 | 0 |  |
| `tests/parity/cases/fault_intrinsics.ofs` | igual | 0 | 0 |  |
| `tests/parity/cases/libc_calloc.ofs` | igual | 0 | 0 |  |
| `tests/parity/cases/libc_file.ofs` | igual | 0 | 0 |  |
| `tests/parity/cases/libc_snprintf.ofs` | igual | 0 | 0 |  |
| `tests/parity/cases/monolith_memcpy.ofs` | igual | 0 | 0 |  |
| `tests/parity/cases/ptr_stone.ofs` | igual | 0 | 0 |  |
| `tests/parity/cases/ptr_u8.ofs` | igual | 0 | 0 |  |
| `tests/parity/cases/qsort_fault_addr.ofs` | igual | 0 | 0 |  |
