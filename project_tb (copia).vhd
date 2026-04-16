-- TB EXAMPLE PFRL 2025-2026 - COMPLETO E CORRETTO


-- ho testato riempimento totale della memoria, per poi estrarre tutto. funziona tutto. ho dovuto correggere il fatto
-- che io attivavo READ per il contatore per spostare gli elementi dopo quello estratto, ma se ho solo un elemento da estrarre
-- non devo spostare niente, quindi vado direttamente a WAIT_DONE.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity projecto_tb is
end projecto_tb;

architecture projecto_tb_arch of projecto_tb is
    constant CLOCK_PERIOD : time := 20 ns;
    signal tb_clk : std_logic := '0';
    signal tb_rst, tb_start, tb_done : std_logic;
    signal tb_o_task_id : std_logic_vector(5 downto 0);
    signal tb_task_priority, tb_op : std_logic_vector(1 downto 0);
    signal tb_i_task_id : std_logic_vector(5 downto 0);

    signal tb_o_mem_addr, exc_o_mem_addr, init_o_mem_addr : std_logic_vector(15 downto 0);
    signal tb_o_mem_data, exc_o_mem_data, init_o_mem_data : std_logic_vector(7 downto 0);
    signal tb_i_mem_data : std_logic_vector(7 downto 0);
    signal tb_o_mem_we, tb_o_mem_en, exc_o_mem_we, exc_o_mem_en, init_o_mem_we, init_o_mem_en : std_logic;

    type ram_type is array (65535 downto 0) of std_logic_vector(7 downto 0);
    signal RAM : ram_type := (OTHERS => "00000000");

    constant SCENARIO_SIZE : integer := 130; 

    type scenario_config_type_t is record
        task_id : std_logic_vector(5 downto 0);
        task_priority : std_logic_vector(1 downto 0);
        op : std_logic_vector(1 downto 0);
    end record scenario_config_type_t;

    type scenario_config_type is array (0 to SCENARIO_SIZE-1) of scenario_config_type_t;
    type scenario_single_result_type is array (0 to 100) of std_logic_vector(7 downto 0); 
    type scenario_result_type is array (0 to SCENARIO_SIZE-1) of scenario_single_result_type;

    signal scenario_config    : scenario_config_type;
    signal scenario_result    : scenario_result_type;

    signal memory_control : std_logic := '0';
    signal first_task_queue : std_logic_vector(5 downto 0);

    component project_reti_logiche is
        port (
        i_clk   : in std_logic;
        i_rst   : in std_logic;
        i_start         : in std_logic;
        i_task_id       : in std_logic_vector(5 downto 0);
        i_task_priority : in std_logic_vector(1 downto 0);
        i_op            : in std_logic_vector(1 downto 0);
        o_done     : out std_logic;
        o_task_id  : out std_logic_vector(5 downto 0);
        o_mem_addr : out std_logic_vector(15 downto 0);
        i_mem_data : in std_logic_vector(7 downto 0);
        o_mem_data : out std_logic_vector(7 downto 0);
        o_mem_we   : out std_logic;
        o_mem_en   : out std_logic
        );
    end component project_reti_logiche;

begin
    UUT : project_reti_logiche
    port map(
        i_clk   => tb_clk,
        i_rst   => tb_rst,
        i_start => tb_start,
        i_task_id   => tb_i_task_id,
        i_task_priority => tb_task_priority,
        i_op => tb_op,
        o_done => tb_done,
        o_task_id => tb_o_task_id,
        o_mem_addr => exc_o_mem_addr,
        i_mem_data => tb_i_mem_data,
        o_mem_data => exc_o_mem_data,
        o_mem_we   => exc_o_mem_we,
        o_mem_en   => exc_o_mem_en
    );

    tb_clk <= not tb_clk after CLOCK_PERIOD/2;

    MEM : process (tb_clk)
    begin
        if rising_edge(tb_clk) then
            if tb_o_mem_en = '1' then
                if tb_o_mem_we = '1' then
                    RAM(to_integer(unsigned(tb_o_mem_addr))) <= tb_o_mem_data after 1 ns;
                    tb_i_mem_data <= tb_o_mem_data after 1 ns;
                else
                    tb_i_mem_data <= RAM(to_integer(unsigned(tb_o_mem_addr))) after 1 ns;
                end if;
            end if;
        end if;
    end process;

    memory_signal_swapper : process(memory_control, init_o_mem_addr, init_o_mem_data,
                                    init_o_mem_en,  init_o_mem_we,   exc_o_mem_addr,
                                    exc_o_mem_data, exc_o_mem_en, exc_o_mem_we)
    begin
        tb_o_mem_addr <= init_o_mem_addr;
        tb_o_mem_data <= init_o_mem_data;
        tb_o_mem_en   <= init_o_mem_en;
        tb_o_mem_we   <= init_o_mem_we;

        if memory_control = '1' then
            tb_o_mem_addr <= exc_o_mem_addr;
            tb_o_mem_data <= exc_o_mem_data;
            tb_o_mem_en   <= exc_o_mem_en;
            tb_o_mem_we   <= exc_o_mem_we;
        end if;
    end process;

    create_scenario : process
        variable v_config : scenario_config_type;
        variable v_result : scenario_result_type;
        
        variable t_id : integer;
        variable curr_ram : scenario_single_result_type := (others => "00000000");
        variable curr_size : integer := 0;
        variable ins_idx : integer;
        variable expected_size : integer;
    begin

        for i in 0 to SCENARIO_SIZE-1 loop
            for j in 0 to 100 loop
                v_result(i)(j) := (others => '0');
            end loop;
        end loop;

        -- Step 0: Pop vuoto
        v_config(0) := (task_id => "000001", task_priority => "11", op => "01");
        
        -- Configurazione Step 1-64 (Push)
        for i in 1 to 64 loop
            t_id := ((i - 1) mod 63) + 1;
            v_config(i).task_id := std_logic_vector(to_unsigned(t_id, 6));
            if i <= 16 then    v_config(i).task_priority := "11";
            elsif i <= 32 then v_config(i).task_priority := "10";
            elsif i <= 48 then v_config(i).task_priority := "01";
            else               v_config(i).task_priority := "00";
            end if;
            v_config(i).op := "10";
        end loop;

        -- Configurazione Step 65-129 (Pop)
        for i in 65 to 129 loop
            v_config(i) := (task_id => "000001", task_priority => "00", op => "01");
        end loop;

        -- Calcolo dinamico della RAM (v_result)
        for i in 0 to SCENARIO_SIZE - 1 loop
            if v_config(i).op = "01" then 
                -- Logica di Estrazione
                if curr_size > 0 then
                    for j in 1 to 63 loop
                        if j < curr_size then
                            curr_ram(j) := curr_ram(j + 1);
                        else
                            curr_ram(j) := "00000000";
                        end if;
                    end loop;
                    curr_size := curr_size - 1;
                end if;
            else 
                -- Logica di Inserimento
                if curr_size < 63 then
                    ins_idx := 1;
                    while ins_idx <= curr_size and curr_ram(ins_idx)(1 downto 0) <= v_config(i).task_priority loop
                        ins_idx := ins_idx + 1;
                    end loop;
                    
                    if curr_size >= ins_idx then
                        for j in 63 downto 1 loop
                            if j >= ins_idx and j <= curr_size then
                                curr_ram(j + 1) := curr_ram(j);
                            end if;
                        end loop;
                    end if;
                    curr_ram(ins_idx) := v_config(i).task_id & v_config(i).task_priority;
                    curr_size := curr_size + 1;
                end if;
            end if;
            
            curr_ram(0) := std_logic_vector(to_unsigned(curr_size, 8));
            v_result(i) := curr_ram;
        end loop;

        -- Riversa le variabili calcolate nei segnali fisici
        scenario_config  <= v_config;
        scenario_result  <= v_result;

        wait for 1 ns; -- Piccolo ritardo per permettere ai segnali di aggiornarsi


        wait for 50 ns;

        tb_start <= '0';
        tb_rst <= '1';
        wait for 100 ns;

        assert (tb_done = '1') or (tb_done = '0' and RAM(0) = "00000000")
            report "TEST FALLITO CONDIZIONE POST RESET NON VALIDA" severity failure;

        tb_rst <= '0';
        memory_control <= '1';  

        wait until falling_edge(tb_done);

        assert RAM(0) = "00000000" report "TEST FALLITO @ OFFSET=0 expected=0 actual=" & integer'image(to_integer(unsigned(RAM(0)))) severity failure;

        wait until falling_edge(tb_clk);
        
        for i in 0 to SCENARIO_SIZE - 1 loop
            
            if i = 0 or scenario_result(i-1)(0) = "00000000" then
                first_task_queue <= "000000";
            else  
                first_task_queue <= scenario_result(i-1)(1)(7 downto 2);
            end if;

            tb_op <= scenario_config(i).op;
            tb_i_task_id <= scenario_config(i).task_id;
            tb_task_priority <= scenario_config(i).task_priority;
            tb_start <= '1';

            wait until rising_edge(tb_done);
            tb_start <= '0';
            
            if scenario_config(i).op = "01" then
                assert first_task_queue = tb_o_task_id 
                    report "TEST FALLITO ESTRAZIONE @ STEP=" & integer'image(i) & " expected task_id=" & integer'image(to_integer(unsigned(first_task_queue))) & " actual task_id=" & integer'image(to_integer(unsigned(tb_o_task_id))) 
                    severity failure;
            end if;
            
            wait until falling_edge(tb_done);
            wait until falling_edge(tb_clk);

            -- Check dell'overflow (solo al passo in cui inseriamo il 64esimo elemento)
            if i = 64 then 
                assert RAM(64) = "00000000" 
                    report "TEST FALLITO @ STEP=" & integer'image(i) & " OVERFLOW! Trovato valore in area proibita: " & integer'image(to_integer(unsigned(RAM(64)))) 
                    severity failure;
            end if;

            -- Check dinamico del contenuto in memoria (ignora la spazzatura post-estrazione)
            expected_size := to_integer(unsigned(scenario_result(i)(0)));
            
            for j in 0 to expected_size loop
                assert RAM(j) = scenario_result(i)(j) 
                    report "TEST FALLITO @ STEP=" & integer'image(i) & " OFFSET=" & integer'image(j) & " expected=" & integer'image(to_integer(unsigned(scenario_result(i)(j)))) & " actual=" & integer'image(to_integer(unsigned(RAM(j)))) 
                    severity failure;
            end loop;
            
            report "Test step " & integer'image(i) & " OK.";
        end loop;

        assert false report "Simulation Ended! TEST PASSATO (130 ITERAZIONI - NO FUNZIONI)" severity failure;
    end process;

end architecture;