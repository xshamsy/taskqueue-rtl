library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity task_counter is
    port(
        clk            : in std_logic;
        rst            : in std_logic;
        en             : in std_logic;
        op             : in std_logic_vector (1 downto 0);
        index          : out unsigned(15 downto 0);
        total_tasks    : in unsigned(7 downto 0);
        is_limit_reached : out std_logic
    );
end task_counter;

architecture behavioral of task_counter is
    signal count         : unsigned(15 downto 0);
    signal start_addr    : unsigned(15 downto 0);
    signal end_addr      : unsigned(15 downto 0);
    signal tasks_extended : unsigned(15 downto 0);
begin
    tasks_extended <= resize(total_tasks, 16);

    process(op, tasks_extended)
    begin
        case op is
            when "00" => -- Increment Priority
                start_addr <= to_unsigned(1, 16);
                end_addr   <= tasks_extended;
            when "01" => -- Extract First Element
                start_addr <= to_unsigned(1, 16);
                end_addr   <= tasks_extended + 1;
            when "10" => -- Insert New Element
                start_addr <= tasks_extended - 1;
                end_addr   <= to_unsigned(0, 16);
            when others => 
                start_addr <= (others => '0');
                end_addr   <= (others => '0');
        end case;
    end process;

    process (clk)
    begin
        if (clk'event and clk='1') then
            if (rst = '1') then
                count <= start_addr;
            elsif(en = '1') then
                if (op = "10") then 
                    count <= count - 1;
                else
                    count <= count + 1;
                end if;
            end if;
        end if;
    end process;

    index <= count;
    is_limit_reached <= '1' when (rst = '0' and count = end_addr) else '0';
end behavioral;

----

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fsm_control_unit is
    port (
        i_clk, i_rst       : in std_logic;
        i_start            : in std_logic;
        i_task_id          : in std_logic_vector(5 downto 0);
        i_task_priority    : in std_logic_vector(1 downto 0);
        i_op               : in std_logic_vector(1 downto 0);
        i_mem_data         : in std_logic_vector(7 downto 0);
        
        -- Counter interface
        cnt_index          : in unsigned(15 downto 0);
        cnt_done           : in std_logic;
        cnt_en             : out std_logic;
        cnt_rst            : out std_logic;
        o_task_count_ref   : out unsigned(7 downto 0);
        
        -- External/Memory interface
        o_done             : out std_logic;
        o_task_id          : out std_logic_vector(5 downto 0);
        o_mem_addr         : out std_logic_vector(15 downto 0);
        o_mem_data         : out std_logic_vector(7 downto 0);
        o_mem_we           : out std_logic;
        o_mem_en           : out std_logic
    );
end fsm_control_unit;

architecture behavioral of fsm_control_unit is
    type state_type is (INIT_MEM, IDLE, EXECUTE, SET_TASK_COUNT, RESET_CNT, READ_MEM, WRITE_MEM, WAIT_FOR_DONE, DONE_STATE);
    signal current_state : state_type;
    
    -- Internal registers -- da togliere, posso usare direttamente quelli dell'interfaccia
    signal reg_task_count : unsigned(7 downto 0);
    signal reg_target_id  : std_logic_vector(5 downto 0);
    signal state_debug    : std_logic_vector(1 to 4);
begin

    o_task_count_ref <= reg_task_count;
    o_task_id        <= reg_target_id;

    -- * Sequential process managing FSM state transitions
    sequential_logic : process(i_clk, i_rst)
    begin
        if(i_rst = '1') then
            current_state <= INIT_MEM;
            reg_task_count <= (others => '0');
            reg_target_id <= (others => '0');
        elsif (i_clk'event and i_clk='1') then
           case current_state is 
                when INIT_MEM =>
                    if(i_mem_data = x"00") then current_state <= IDLE; end if;    
                when IDLE =>
                    if(i_start = '1') then current_state <= EXECUTE; end if;
                when EXECUTE =>
                    if (i_op = "11") then current_state <= WAIT_FOR_DONE;
                    else current_state <= SET_TASK_COUNT; end if;
                when SET_TASK_COUNT =>
                    case i_op is 
                        when "00" =>
                            reg_task_count <= unsigned(i_mem_data);
                            if(i_mem_data = x"00") then current_state <= WAIT_FOR_DONE;
                            else current_state <= RESET_CNT; end if;
                        when "01" => 
                            if(i_mem_data = x"00") then 
                                reg_target_id <= (others => '0');
                                reg_task_count <= (others => '0');
                                current_state <= WAIT_FOR_DONE;
                            else
                                reg_task_count <= unsigned(i_mem_data) - 1;
                                current_state <= RESET_CNT; end if;
                        when "10" =>
                            if(i_mem_data = "00111111") then current_state <= WAIT_FOR_DONE;
                            else
                                reg_task_count <= unsigned(i_mem_data) + 1;
                                current_state <= RESET_CNT; end if;
                        when others =>
                    end case;
                when RESET_CNT => current_state <= READ_MEM;
                when READ_MEM => current_state <= WRITE_MEM;
                when WRITE_MEM =>
                    case i_op is
                        when "00" =>
                            if(unsigned(i_mem_data(1 downto 0)) < 3 and cnt_done = '0') then current_state <= READ_MEM;
                            else current_state <= WAIT_FOR_DONE; end if;
                        when "01" =>
                            if(cnt_index = 1) then reg_target_id <= i_mem_data(7 downto 2); end if;
                            if cnt_done = '1' then current_state <= WAIT_FOR_DONE;
                            else current_state <= READ_MEM; end if;
                        when "10" =>
                            if(cnt_done = '1' or unsigned(i_task_priority) >= unsigned(i_mem_data(1 downto 0))) then current_state <= WAIT_FOR_DONE;
                            else current_state <= READ_MEM; end if;   
                        when others =>
                    end case;
                when WAIT_FOR_DONE => current_state <= DONE_STATE;
                when DONE_STATE => 
                    reg_task_count <= (others => '0');
                    if i_start = '0' then current_state <= IDLE; end if;
            end case; 
        end if;
    end process;

    -- * Combinatorial process for outputs
    combinatorial_logic : process(current_state, i_op, i_mem_data, cnt_index, i_task_id, i_task_priority, cnt_done)    
    begin 
        o_mem_en <= '0'; o_mem_we <= '0'; o_mem_addr <= (others => '0'); o_mem_data <= (others => '0');
        o_done <= '0'; cnt_rst <= '0'; cnt_en <= '0';
        case current_state is
            when INIT_MEM =>
                o_mem_en <= '1'; o_mem_we <= '1'; o_done <='1'; cnt_rst <= '1';
            when WAIT_FOR_DONE => null;
            when IDLE => null;
            when EXECUTE =>
                o_mem_en <= '1';
                if (i_op = "11") then o_mem_we <= '1'; end if;
            when SET_TASK_COUNT =>
                o_mem_en <= '1';
                if(i_op = "01" and i_mem_data /= "00000000") then 
                    o_mem_we <= '1'; o_mem_data <= std_logic_vector(unsigned(i_mem_data) - 1);
                elsif(i_op = "10" and unsigned(i_mem_data) /= "00111111") then 
                    o_mem_we <= '1'; o_mem_data <= std_logic_vector(unsigned(i_mem_data) + 1);
                end if;
            when RESET_CNT => cnt_rst <= '1';
            when READ_MEM =>
                o_mem_en <= '1'; o_mem_addr <= std_logic_vector(cnt_index);
            when WRITE_MEM => 
                cnt_en <= '1'; o_mem_en <= '1'; o_mem_we <= '1';
                case i_op is
                when "00" =>
                    o_mem_addr <= std_logic_vector(cnt_index);
                    if(unsigned(i_mem_data(1 downto 0)) < 3) then o_mem_data <= std_logic_vector(unsigned(i_mem_data) + 1);
                    else o_mem_addr <= std_logic_vector(cnt_index); o_mem_data <= i_mem_data; end if;
                when "01" =>
                    if(cnt_index /= 1) then
                        o_mem_addr <= std_logic_vector(cnt_index - 1); o_mem_data <= i_mem_data;
                    else o_mem_we <= '0'; end if;
                when "10" =>
                    o_mem_addr <= std_logic_vector(cnt_index + 1);
                    if(cnt_done = '1' or unsigned(i_task_priority) >= unsigned(i_mem_data(1 downto 0))) then
                        o_mem_data <= i_task_id & i_task_priority;
                    else o_mem_data <= i_mem_data; end if;   
                when others =>
                end case;
            when DONE_STATE => o_done<='1';
        end case;
    end process;

    -- * State debug mapping
    debug_proc : process(current_state)
    begin
        case current_state is
            when INIT_MEM       => state_debug <= "0000";
            when IDLE           => state_debug <= "0001";
            when EXECUTE        => state_debug <= "0010";
            when SET_TASK_COUNT => state_debug <= "0011";
            when RESET_CNT      => state_debug <= "0100";
            when READ_MEM       => state_debug <= "0101";
            when WRITE_MEM      => state_debug <= "0110";
            when WAIT_FOR_DONE  => state_debug <= "0111";
            when DONE_STATE     => state_debug <= "1000";
        end case;
    end process;
end behavioral;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- =================================================================
-- TOP LEVEL ENTITY: project_reti_logiche
-- =================================================================
entity project_reti_logiche is
    port (
        i_clk, i_rst    : in std_logic;
        i_start         : in std_logic;
        i_task_id       : in std_logic_vector(5 downto 0);
        i_task_priority : in std_logic_vector(1 downto 0);
        i_op            : in std_logic_vector(1 downto 0);
        o_done          : out std_logic;
        o_task_id       : out std_logic_vector(5 downto 0);
        o_mem_addr      : out std_logic_vector(15 downto 0);
        i_mem_data      : in std_logic_vector(7 downto 0);
        o_mem_data      : out std_logic_vector(7 downto 0);
        o_mem_we        : out std_logic;
        o_mem_en        : out std_logic
    );
end project_reti_logiche;

architecture structural of project_reti_logiche is 

    -- Interconnection signals
    signal sig_cnt_en      : std_logic;    
    signal sig_cnt_index   : unsigned(15 downto 0);
    signal sig_cnt_done    : std_logic;
    signal sig_cnt_rst     : std_logic;
    signal sig_task_count  : unsigned(7 downto 0);

begin

    -- Control Unit Instance
    CU : entity work.fsm_control_unit
    port map(
        i_clk            => i_clk,
        i_rst            => i_rst,
        i_start          => i_start,
        i_task_id        => i_task_id,
        i_task_priority  => i_task_priority,
        i_op             => i_op,
        i_mem_data       => i_mem_data,
        cnt_index        => sig_cnt_index,
        cnt_done         => sig_cnt_done,
        cnt_en           => sig_cnt_en,
        cnt_rst          => sig_cnt_rst,
        o_task_count_ref => sig_task_count,
        o_done           => o_done,
        o_task_id        => o_task_id,
        o_mem_addr       => o_mem_addr,
        o_mem_data       => o_mem_data,
        o_mem_we         => o_mem_we,
        o_mem_en         => o_mem_en
    );

    -- Datapath (Counter) Instance
    DP : entity work.task_counter
    port map(
        clk             => i_clk,
        rst             => sig_cnt_rst,
        en              => sig_cnt_en,
        op              => i_op,
        index           => sig_cnt_index,
        num             => sig_task_count,
        fine_conteggio  => sig_cnt_done
    );

end structural;