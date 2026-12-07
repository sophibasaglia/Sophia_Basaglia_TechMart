<div align="center">

# 🏢 TechMart Corporate Systems (`db_techmart`)

**Homologação Técnica em Banco de Dados Relacionais — Modelagem, Implementação, Programação e Administração**

![MySQL](https://img.shields.io/badge/MySQL-8.0+-005C84?style=for-the-badge&logo=mysql&logoColor=white)
![Normalização](https://img.shields.io/badge/Modelagem-3FN-2ea44f?style=for-the-badge)
![Status](https://img.shields.io/badge/Status-Homologado-blue?style=for-the-badge)

</div>

---

## 📋 Sobre o Projeto

O **`db_techmart`** é o banco de dados corporativo projetado para unificar e automatizar as operações da rede **TechMart Corporate Systems**. A solução resolve falhas críticas de controle de estoque, duplicidade de cadastros, falta de rastreabilidade comercial e vulnerabilidades de acesso, estruturando toda a regra de negócio diretamente no SGBD ao longo de **3 Sprints integradas**.

---

## 📦 Estrutura da Entrega

A pasta compactada (`Nome_Sobrenome_TechMart.zip`) contém os 4 artefatos obrigatórios:

```text
📦 Nome_Sobrenome_TechMart.zip
 ┣ 📜 01_sprint1_ddl.sql             # Estrutura física do banco de dados (3FN)
 ┣ 📜 02_sprint2_dml_dql.sql         # Carga inicial de dados e 10 relatórios da diretoria
 ┣ 📜 03_sprint3_automacao_dcl.sql   # Procedure, Function, Triggers e Controle de Acesso
 ┗ 📜 04_backup_db_techmart_full.sql # Dump completo de contingência (dados + rotinas)
```

---

## 🗺️ Arquitetura por Sprints

| Sprint | Arquivo | Escopo Técnico Implementado |
| :--- | :--- | :--- |
| **Sprint 1** | `01_sprint1_ddl.sql` | Criação do banco e de **10 tabelas normalizadas (3FN)** com `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `DEFAULT` e auto-relacionamento hierárquico em `colaboradores`. |
| **Sprint 2** | `02_sprint2_dml_dql.sql` | Inserção ordenada de dados respeitando a integridade referencial + **10 consultas analíticas** (`JOINs`, `GROUP BY`, `HAVING`, `EXISTS`, `NOT EXISTS`, `UNION ALL` e `CTE`). |
| **Sprint 3** | `03_sprint3_automacao_dcl.sql` | **Stored Procedure** promocional, **Function** de fidelidade, **3 Triggers** reativas de estoque/faturamento e **3 perfis de acesso** com privilégios mínimos (`DCL`). |
| **Contingência** | `04_backup_db_techmart_full.sql` | Exportação lógica completa via `mysqldump` incluindo tabelas, registros, rotinas armazenadas e gatilhos. |

---

## ⚙️ Automação e Regras de Negócio (Sprint 3)

### 🔹 Rotinas Programadas
- **`sp_aplicar_desconto_categoria`**: Aplica reajustes promocionais por categoria validando a trava de segurança (`0% < desconto <= 50%`) e registrando o evento em `log_auditoria_operacoes`.
- **`fn_classificar_fidelidade_cliente`**: Classifica automaticamente os clientes com base no histórico de compras em `DIAMANTE`, `OURO`, `PRATA` ou `PROSPECT (SEM COMPRAS)`.

### 🔹 Blindagem Reativa (`Triggers` em `itens_pedido`)
1. **`BEFORE INSERT`**: Bloqueia vendas acima do saldo disponível em estoque (`SIGNAL SQLSTATE '45000'`) e preenche o preço oficial de tabela caso seja informado `0` ou `NULL`.
2. **`AFTER INSERT`**: Deduz automaticamente a quantidade vendida do estoque, soma o subtotal ao `valor_total` do pedido e grava a baixa na auditoria.
3. **`AFTER DELETE`**: Estorna as unidades devolvidas ao estoque, abate o valor do total do pedido e registra a operação na auditoria.

### 🔹 Perfis de Segurança (`DCL`)
- **`admin_dba`**: Controle total sobre `db_techmart` com `GRANT OPTION`.
- **`gerente_comercial`**: Leitura em todas as tabelas e execução das rotinas comerciais (sem permissão de `UPDATE` manual em `produtos`).
- **`operador_pdv`**: Leitura em `produtos` e `clientes`; leitura e inserção restritas a `pedidos` e `itens_pedido`.

---

## ▶️ Guia de Execução

> ⚠️ **Importante:** Execute os arquivos rigorosamente na ordem numerada. As *Triggers* do Arquivo 03 devem ser criadas somente após a carga histórica do Arquivo 02 para não recalcular os pedidos já consolidados.

```sql
-- 1. Criar estrutura física
SOURCE 01_sprint1_ddl.sql;

-- 2. Popular dados e validar relatórios gerenciais
SOURCE 02_sprint2_dml_dql.sql;

-- 3. Ativar automações, triggers e usuários
SOURCE 03_sprint3_automacao_dcl.sql;
```

---

## 🛡️ Plano de Contingência (Backup & Restore)

Comandos executados via terminal para comprovação de continuidade operacional:

```bash
# Exportação completa (estrutura, dados, procedures, functions e triggers)
mysqldump -u root -p --routines --triggers --databases db_techmart > 04_backup_db_techmart_full.sql

# Restauração completa após simulação de falha
mysql -u root -p < 04_backup_db_techmart_full.sql
```