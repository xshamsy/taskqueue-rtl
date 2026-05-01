-- TB EXAMPLE PFRL 2025-2026 - HANDSHAKE STRESS TEST (35+ ITERAZIONI)

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_second is
end tb_second;

architecture tb_second_arch of tb_second is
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

    signal memory_control : std_logic := '0';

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

    -- Memoria simulata (necessaria per non far bloccare il componente in lettura)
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

    -- ====================================================================
    -- PROCESSO DI STRESS TEST HANDSHAKE
    -- ====================================================================
    handshake_test : process
        variable delay_start_low : integer;
        variable delay_next_start : integer;
    begin
        wait for 50 ns;

        -- RESET INIZIALE
        tb_start <= '0';
        tb_rst <= '1';
        wait for 100 ns;

        tb_rst <= '0';
        memory_control <= '1';  
        wait until falling_edge(tb_done);
        wait until falling_edge(tb_clk);

        report ">>> INIZIO LOOP DI 35 TEST HANDSHAKE FUZZING...";

        for i in 1 to 35 loop
            
            -- 1. Setup operazione (Varia pseudo-casualmente in base all'indice 'i')
            if (i mod 4) = 0 then 
                tb_op <= "01"; -- Pop
            elsif (i mod 5) = 0 then 
                tb_op <= "00"; -- Dec Priority
            elsif (i mod 15) = 0 then 
                tb_op <= "11"; -- Clear
            else 
                tb_op <= "10"; -- Push
            end if;
            
            tb_i_task_id <= std_logic_vector(to_unsigned((i mod 60) + 1, 6));
            tb_task_priority <= std_logic_vector(to_unsigned(i mod 4, 2));

            -- 2. Avvio Operazione
            tb_start <= '1';

            -- 3. Aspetto il completamento
            wait until rising_edge(tb_done);

            -- 4. Fuzzing ritardo abbassamento START (da 0 a 24 cicli)
            delay_start_low := (i * 7) mod 25; 
            
            if delay_start_low > 0 then
                for d in 1 to delay_start_low loop
                    wait until rising_edge(tb_clk);
                    -- ASSERZIONE CRITICA: DONE non deve MAI scendere se START è ancora 1
                    assert tb_done = '1' 
                        report "ERRORE FATALE: DONE e' sceso a 0 ma START e' ancora a 1! [Iterazione " & integer'image(i) & "]" 
                        severity failure;
                end loop;
            end if;

            -- 5. Abbasso START per chiudere l'handshake
            tb_start <= '0';

            -- 6. Aspetto che il componente confermi abbassando DONE
            wait until falling_edge(tb_done);

            -- 7. Fuzzing reattività Back-to-Back (da 0 a 5 cicli)
            delay_next_start := (i * 11) mod 6;
            
            if delay_next_start > 0 then
                for d in 1 to delay_next_start loop
                    wait until falling_edge(tb_clk);
                end loop;
            else
                -- Caso 0: Operazione immediatamente al clock successivo (Back-to-Back estremo)
                wait until falling_edge(tb_clk);
            end if;
            
            report "Iterazione Handshake " & integer'image(i) & " superata con successo.";
        end loop;

        -- ====================================================================
        -- TEST CRITICI RESET ASINCRONO
        -- ====================================================================
        report ">>> INIZIO TEST CRITICI SUI RESET ASINCRONI...";

        -- TEST A: Reset asincrono a metà calcolo
        wait until falling_edge(tb_clk);
        tb_op <= "10"; tb_i_task_id <= "111111"; tb_start <= '1';
        wait for CLOCK_PERIOD * 2; -- Aspetto che la FSM entri negli stati operativi
        
        tb_rst <= '1'; -- Colpo di reset!
        wait for CLOCK_PERIOD * 1.5;
        tb_start <= '0';
        tb_rst <= '0';
        
        wait until falling_edge(tb_done);
        assert RAM(0) = "00000000" report "ERRORE: RAM non azzerata dopo Reset a meta' calcolo." severity failure;
        report ">>> TEST RESET A META' CALCOLO: SUPERATO.";

        -- TEST B: Reset asincrono mentre DONE=1 e aspetta che START scenda
        wait until falling_edge(tb_clk);
        tb_op <= "10"; tb_i_task_id <= "000111"; tb_start <= '1';
        wait until rising_edge(tb_done); -- La FSM si ferma aspettando START = 0
        wait for CLOCK_PERIOD * 3;
        
        tb_rst <= '1'; -- Colpo di reset proprio ora!
        wait for CLOCK_PERIOD * 2;
        tb_start <= '0';
        tb_rst <= '0';

        wait until falling_edge(tb_done);
        assert RAM(0) = "00000000" report "ERRORE: RAM non azzerata dopo Reset in WAIT_START_LOW." severity failure;
        report ">>> TEST RESET DURANTE WAIT_START_LOW: SUPERATO.";

        assert false report "Simulation Ended! TUTTI I TEST HANDSHAKE SUPERATI." severity failure;
    end process;

end architecture;