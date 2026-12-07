/* =====================================================================
   HOMOLOGAÇÃO TÉCNICA: TECHMART CORPORATE SYSTEMS (db_techmart)
   CANDIDATA: Sophia Basaglia Carneiro
   TURMA: 2ºEM | DATA: 04/12/2026
   ARQUIVO: 01_sprint1_automacao_dcl.sql
   ===================================================================== */
   
USE db_techmart;

DELIMITER //

-- =====================================================================
-- PARTE 3.1: AUTOMAÇÃO DE PROCESSOS COMERCIAIS (PROCEDURE E FUNCTION)
-- =====================================================================
-- 1. Campanha Promocional Automatizada
CREATE PROCEDURE sp_aplicar_desconto_categoria(
    IN p_id_categoria INT,
    IN p_percentual DECIMAL(5, 2)
)
BEGIN
    DECLARE v_qtd_remarcados INT DEFAULT 0;

    IF p_percentual <= 0 OR p_percentual > 50 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Erro: O percentual de desconto deve ser maior que 0% e no maximo 50%.';
    END IF;

    UPDATE produtos
    SET preco_unitario = preco_unitario - (preco_unitario * (p_percentual / 100))
    WHERE id_categoria = p_id_categoria;

    SET v_qtd_remarcados = ROW_COUNT();

    INSERT INTO log_auditoria_operacoes (tipo_operacao, descricao, usuario_banco)
    VALUES (
        'CAMPANHA_DESCONTO',
        CONCAT('Desconto de ', p_percentual, '% aplicado na categoria ', p_id_categoria, '. Produtos remarcados: ', v_qtd_remarcados),
        USER()
    );
END //

-- 2. Classificador Automático de Clientes
CREATE FUNCTION fn_classificar_fidelidade_cliente(p_id_cliente INT)
RETURNS VARCHAR(30)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total_gasto DECIMAL(10, 2) DEFAULT 0.00;

    SELECT COALESCE(SUM(valor_total), 0.00)
    INTO v_total_gasto
    FROM pedidos
    WHERE id_cliente = p_id_cliente;

    IF v_total_gasto > 10000.00 THEN
        RETURN 'DIAMANTE';
    ELSEIF v_total_gasto >= 2000.00 THEN
        RETURN 'OURO';
    ELSEIF v_total_gasto >= 1.00 THEN
        RETURN 'PRATA';
    ELSE
        RETURN 'PROSPECT (SEM COMPRAS)';
    END IF;
END //


-- =====================================================================
-- PARTE 3.2: BLINDAGEM REATIVA DE ESTOQUE E FATURAMENTO (TRIGGERS)
-- =====================================================================
-- 1. Barreira Contra Furo de Estoque e Preenchimento de Preço Oficial (BEFORE INSERT)
CREATE TRIGGER trg_itens_pedido_before_insert
BEFORE INSERT ON itens_pedido
FOR EACH ROW
BEGIN
    DECLARE v_estoque_atual INT;
    DECLARE v_preco_oficial DECIMAL(10, 2);

    SELECT quantidade_estoque, preco_unitario
    INTO v_estoque_atual, v_preco_oficial
    FROM produtos
    WHERE id_produto = NEW.id_produto;

    IF NEW.quantidade > v_estoque_atual THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Erro: Quantidade solicitada excede o saldo disponivel em estoque.';
    END IF;

    IF NEW.preco_unitario IS NULL OR NEW.preco_unitario <= 0 THEN
        SET NEW.preco_unitario = v_preco_oficial;
    END IF;
END //

-- 2. Baixa de Prateleira e Atualização da Conta (AFTER INSERT)
CREATE TRIGGER trg_itens_pedido_after_insert
AFTER INSERT ON itens_pedido
FOR EACH ROW
BEGIN
    UPDATE produtos
    SET quantidade_estoque = quantidade_estoque - NEW.quantidade
    WHERE id_produto = NEW.id_produto;

    UPDATE pedidos
    SET valor_total = valor_total + (NEW.quantidade * NEW.preco_unitario)
    WHERE id_pedido = NEW.id_pedido;

    INSERT INTO log_auditoria_operacoes (tipo_operacao, descricao, usuario_banco)
    VALUES (
        'BAIXA_ESTOQUE',
        CONCAT('Baixa de ', NEW.quantidade, ' unidade(s) do produto ', NEW.id_produto, ' no pedido ', NEW.id_pedido),
        USER()
    );
END //

-- 3. Devolução de Mercadoria e Estorno (AFTER DELETE)
CREATE TRIGGER trg_itens_pedido_after_delete
AFTER DELETE ON itens_pedido
FOR EACH ROW
BEGIN
    UPDATE produtos
    SET quantidade_estoque = quantidade_estoque + OLD.quantidade
    WHERE id_produto = OLD.id_produto;

    UPDATE pedidos
    SET valor_total = valor_total - (OLD.quantidade * OLD.preco_unitario)
    WHERE id_pedido = OLD.id_pedido;

    INSERT INTO log_auditoria_operacoes (tipo_operacao, descricao, usuario_banco)
    VALUES (
        'ESTORNO_ESTOQUE',
        CONCAT('Devolucao de ', OLD.quantidade, ' unidade(s) do produto ', OLD.id_produto, ' referente ao pedido ', OLD.id_pedido),
        USER()
    );
END //

DELIMITER ;


-- =====================================================================
-- PARTE 3.3: PERFIS DE ACESSO E SEGURANÇA DA INFORMAÇÃO (DCL)
-- =====================================================================
-- Criação das 3 credenciais locais
CREATE USER 'admin_dba'@'localhost' IDENTIFIED BY 'Dba@Tech2026';
CREATE USER 'gerente_comercial'@'localhost' IDENTIFIED BY 'Gerente@2026';
CREATE USER 'operador_pdv'@'localhost' IDENTIFIED BY 'Pdv@2026';

-- 1. Permissões do Administrador do Banco
GRANT ALL PRIVILEGES ON db_techmart.* TO 'admin_dba'@'localhost' WITH GRANT OPTION;

-- 2. Permissões iniciais do Gerente Comercial
GRANT SELECT ON db_techmart.* TO 'gerente_comercial'@'localhost';
GRANT UPDATE ON db_techmart.produtos TO 'gerente_comercial'@'localhost';
GRANT EXECUTE ON PROCEDURE db_techmart.sp_aplicar_desconto_categoria TO 'gerente_comercial'@'localhost';
GRANT EXECUTE ON FUNCTION db_techmart.fn_classificar_fidelidade_cliente TO 'gerente_comercial'@'localhost';

-- 3. Permissões do Operador de Caixa (PDV)
GRANT SELECT ON db_techmart.produtos TO 'operador_pdv'@'localhost';
GRANT SELECT ON db_techmart.clientes TO 'operador_pdv'@'localhost';
GRANT SELECT, INSERT ON db_techmart.pedidos TO 'operador_pdv'@'localhost';
GRANT SELECT, INSERT ON db_techmart.itens_pedido TO 'operador_pdv'@'localhost';

-- 4. Ajuste de Auditoria: revogação de alteração direta na tabela produtos
REVOKE UPDATE ON db_techmart.produtos FROM 'gerente_comercial'@'localhost';

FLUSH PRIVILEGES;


-- =====================================================================
-- COMANDOS DE TESTE UTILIZADOS PARA VALIDAÇÃO (COMENTADOS)
-- =====================================================================
/*
-- Teste da Procedure (erro esperado com desconto > 50% ou <= 0%):
CALL sp_aplicar_desconto_categoria(2, 60);
CALL sp_aplicar_desconto_categoria(2, 0);

-- Teste da Procedure (desconto válido de 10% na categoria 2):
CALL sp_aplicar_desconto_categoria(2, 10);
SELECT * FROM produtos WHERE id_categoria = 2;
SELECT * FROM log_auditoria_operacoes;

-- Teste da Function de Fidelidade:
SELECT id_cliente, nome_cliente, fn_classificar_fidelidade_cliente(id_cliente) AS selo_fidelidade FROM clientes;

-- Teste das Triggers (bloqueio de estoque, preço zerado, baixa e estorno):
INSERT INTO itens_pedido (id_pedido, id_produto, quantidade, preco_unitario) VALUES (5001, 1005, 999, 1500.00); -- Deve falhar
INSERT INTO itens_pedido (id_pedido, id_produto, quantidade, preco_unitario) VALUES (5006, 1004, 2, 0.00); -- Preenche preço oficial e baixa estoque
DELETE FROM itens_pedido WHERE id_pedido = 5006 AND id_produto = 1004; -- Devolve estoque e abate total
SELECT * FROM log_auditoria_operacoes;
*/


-- =====================================================================
-- PARTE 3.4: PLANO DE CONTINGÊNCIA (BACKUP E RESTORE NO TERMINAL)
-- =====================================================================
-- Comando de Backup executado: mysqldump -u root -p --routines --triggers --databases db_techmart > 04_backup_db_techmart_full.sql
-- Simulação de pane no MySQL: DROP DATABASE db_techmart;
-- Comando de Restore executado: mysql -u root -p < 04_backup_db_techmart_full.sql