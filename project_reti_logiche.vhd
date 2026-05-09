-- ***************************************************************************************************************************************************
--  ______________________
-- |                      |
-- |    COUNTER MODULE    |
-- |______________________|
--

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity counter is
    port(
        i_clk, i_init, i_en : in std_logic;
        i_op : in std_logic_vector (1 downto 0);
        i_num_elements : in unsigned(7 downto 0);
        o_index_address : out unsigned(15 downto 0);
        o_limit_reached : out std_logic
    );
end counter;

architecture counter_arch of counter is
    signal count            : unsigned(15 downto 0);
    signal initial_address  : unsigned(15 downto 0);
    signal target_address   : unsigned(15 downto 0);

begin

    process(i_op, i_num_elements)
    begin
        case i_op is
            when "00" => 
                initial_address <= to_unsigned(1, 16);
                target_address <= resize(i_num_elements, 16);
            when "01" => 
                initial_address <= to_unsigned(1, 16);
                target_address <= resize(i_num_elements, 16) + 1;
            when "10" => 
                initial_address <= resize(i_num_elements, 16) - 1;
                target_address <= to_unsigned(0, 16);
            when others => 
                initial_address <= to_unsigned(0, 16);
                target_address <= to_unsigned(0, 16);
        end case;
    end process;

    process (i_clk)
    begin
        if (i_clk'event and i_clk='1') then
            if (i_init = '1') then
                count <= initial_address;
            elsif(i_en = '1') then
                if (i_op = "10") then 
                    count <= count - 1;
                else
                    count <= count + 1;
                end if;
            end if;
        end if;
    end process;

    o_index_address <= count;
    
    o_limit_reached <= '1' when (i_init = '0' and count = target_address) else '0';

end architecture counter_arch;

-- ***************************************************************************************************************************************************
--  __________________
-- |                  |
-- |    FSM MODULE    |
-- |__________________|
--

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fsm is
	port (
        -- clock and reset
        i_clk   : in std_logic;
        i_rst   : in std_logic;
    
        -- memory interface
        i_start     	: in std_logic;
        i_task_id   	: in std_logic_vector(5 downto 0);
        i_task_priority : in std_logic_vector(1 downto 0);
        i_op            : in std_logic_vector(1 downto 0);
        i_mem_data : in std_logic_vector(7 downto 0);

        o_done     : out std_logic;
        o_task_id  : out std_logic_vector(5 downto 0);
        o_mem_addr : out std_logic_vector(15 downto 0);
        o_mem_data : out std_logic_vector(7 downto 0);
        o_mem_we   : out std_logic;
        o_mem_en   : out std_logic;

        -- counter interface
        i_counter_done  : in std_logic;
        i_counter_index : in unsigned(15 downto 0);

        o_counter_en    : out std_logic;
        o_counter_rst   : out std_logic;
        o_num_elements  : out unsigned(7 downto 0);
        o_sel_op        : out std_logic_vector(1 downto 0)
    );
end fsm;

architecture fsm_arch of fsm is 
    signal num_state    : std_logic_vector(1 to 4);
    signal task_to_add  : std_logic_vector(7 downto 0);
    signal insert_en    : std_logic;

    type S is (INIT_MEM, IDLE, EXECUTE, SET_NUM_ELEMS, RESET_CNT, READ, WRITE, WAIT_DONE, DONE);
    signal curr_state   : S;
    
    signal op_buffer    : std_logic_vector(1 downto 0);

begin
    
    o_sel_op <= op_buffer;
    insert_en <= '1' when curr_state = WRITE and (unsigned(task_to_add(1 downto 0)) >= unsigned(i_mem_data(1 downto 0)) or i_counter_done = '1') else '0';

    sequential_process : process(i_clk, i_rst)
    begin
        if(i_rst = '1') then
            curr_state <= INIT_MEM;
            o_num_elements <= (others => '0');
            o_task_id <= (others => '0');
            op_buffer <= "11";
        elsif (i_clk'event and i_clk='1') then
           case curr_state is 
                when INIT_MEM =>
                    if(i_mem_data = x"00") then
                        curr_state <= IDLE;
                    end if;    
                                         
                when IDLE =>
                    if(i_start = '1') then
                        op_buffer <= i_op;
                        task_to_add <= i_task_id & i_task_priority;
                        curr_state <= EXECUTE;
                    end if;
                    
                when EXECUTE =>
                    if (op_buffer = "11") then
                        curr_state <= WAIT_DONE;
                    else
                        curr_state <= SET_NUM_ELEMS;
                    end if;
                    
                when SET_NUM_ELEMS =>
                    case op_buffer is 
                        when "00" =>
                            o_num_elements <= unsigned(i_mem_data);
                            if(i_mem_data = x"00") then 
                                curr_state <= WAIT_DONE;
                            else
                                curr_state <= RESET_CNT;
                            end if;
                        when "01" => 
                            if(i_mem_data = x"00") then 
                                o_task_id <= (others => '0');
                                o_num_elements <= (others => '0');
                                curr_state <= WAIT_DONE;
                            else
                                o_num_elements <= unsigned(i_mem_data) - 1;
                                curr_state <= RESET_CNT;
                            end if;
                        when "10" =>
                            if(i_mem_data = "00111111") then
                                curr_state <= WAIT_DONE;
                            else
                                o_num_elements <= unsigned(i_mem_data) + 1;
                                curr_state <= RESET_CNT;
                            end if;
                        when others =>
                    end case;
                
                when RESET_CNT => 
                    curr_state <= READ;

                when READ =>
                    curr_state <= WRITE;
                    
                when WRITE =>
                    case op_buffer is
                        when "00" =>
                            if(i_mem_data(1 downto 0) = "11" or i_counter_done = '1') then
                                curr_state <= WAIT_DONE;
                            else 
                                curr_state <= READ;
                            end if;
                        when "01" =>

                            if(i_counter_index = 1) then
                                o_task_id <= i_mem_data(7 downto 2);
                            end if;

                            if(i_counter_done = '1') then
                                curr_state <= WAIT_DONE;
                            else 
                                curr_state <= READ;
                            end if;
                        when "10" =>
                            if(insert_en = '1') then
                                curr_state <= WAIT_DONE;
                            else  
                                curr_state <= READ;
                            end if;   
                        when others =>
                    end case;
                    
                when WAIT_DONE => 
                    curr_state <= DONE;
                when DONE => 
                    if i_start = '0' then
                        curr_state <= IDLE;
                    end if;
            end case; 
        end if;
    end process;
    

    combinatorial_process : process(curr_state, op_buffer, i_mem_data, i_counter_index, task_to_add, insert_en)    
    begin 
        o_mem_en <= '0';
        o_mem_we <= '0';
        o_mem_addr <= (others => '0');
        o_mem_data <= (others => '0');
        o_done <= '0';
        o_counter_rst <= '0';
        o_counter_en <= '0';

        case curr_state is
            when INIT_MEM =>
                o_mem_en <= '1';
                o_mem_we <= '1';
                o_done <='1';
                o_counter_rst <= '1';

            when WAIT_DONE => null;

            when IDLE => null;
                
            when EXECUTE =>
                o_mem_en <= '1';
                if (op_buffer = "11") then
                    o_mem_we <= '1';
                end if;
                
            when SET_NUM_ELEMS =>
                if(op_buffer = "01" and i_mem_data /= "00000000") then 
                    o_mem_en <= '1';
                    o_mem_we <= '1';
                    o_mem_data <= std_logic_vector(unsigned(i_mem_data) - 1);
                elsif(op_buffer = "10" and i_mem_data /= "00111111") then 
                    o_mem_en <= '1';
                    o_mem_we <= '1';
                    o_mem_data <= std_logic_vector(unsigned(i_mem_data) + 1);
                end if;
                 
            
            when RESET_CNT => 
                o_counter_rst <= '1';

            when READ =>
                o_mem_en <= '1';
                o_mem_addr <= std_logic_vector(i_counter_index);
                
            when WRITE => 
                o_counter_en <= '1';

                case op_buffer is
                    when "00" =>
                        if(i_mem_data(1 downto 0) /= "11") then
                            o_mem_en <= '1';
                            o_mem_we <= '1';
                            o_mem_addr <= std_logic_vector(i_counter_index);
                            o_mem_data <= std_logic_vector(unsigned(i_mem_data) + 1);
                        end if;
                        
                    when "01" =>
                        if(i_counter_index /= 1) then
                            o_mem_en <= '1';
                            o_mem_we <= '1';
                            o_mem_addr <= std_logic_vector(i_counter_index - 1);
                            o_mem_data <= i_mem_data;
                        end if;
                        
                    when "10" =>
                        o_mem_en <= '1';
                        o_mem_we <= '1';
                        o_mem_addr <= std_logic_vector(i_counter_index + 1);
                        
                        if(insert_en = '1') then
                            o_mem_data <= task_to_add;
                        else  
                            o_mem_data <= i_mem_data;
                        end if;   
                    when others =>
                end case;
                
            when DONE => 
                o_done<='1';
        end case;
    end process;

    process(curr_state)
    begin
        case curr_state is
            when INIT_MEM => num_state <= "0000"; -- 0
            when IDLE => num_state <= "0001"; -- 1
            when EXECUTE => num_state <= "0010"; -- 2
            when SET_NUM_ELEMS => num_state <= "0011"; -- 3
            when RESET_CNT => num_state <= "0100"; -- 4
            when READ => num_state <= "0101"; -- 5
            when WRITE => num_state <= "0110"; -- 6
            when WAIT_DONE => num_state <= "0111"; -- 7
            when DONE => num_state <= "1000"; -- 8
        end case;
    end process;
end architecture fsm_arch;

-- ***************************************************************************************************************************************************
--  ____________________________
-- |                            |
-- |    PROJECT_RETI_LOGICHE    |
-- |____________________________|
--
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity project_reti_logiche is
	port (
        i_clk   : in std_logic;
        i_rst   : in std_logic;
    
        i_start     	: in std_logic;
        i_task_id   	: in std_logic_vector(5 downto 0);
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
end project_reti_logiche;

architecture project_arch of project_reti_logiche is

component counter is
    port(
        -- fsm interface
        i_clk, i_init, i_en : in std_logic;
        i_op : in std_logic_vector (1 downto 0);
        i_num_elements : in unsigned(7 downto 0);

        o_index_address : out unsigned(15 downto 0);
        o_limit_reached : out std_logic
    );
end component counter;

component fsm is
    port (
        -- clock and reset
        i_clk   : in std_logic;
        i_rst   : in std_logic;
    
        -- memory interface
        i_start     	: in std_logic;
        i_task_id   	: in std_logic_vector(5 downto 0);
        i_task_priority : in std_logic_vector(1 downto 0);
        i_op            : in std_logic_vector(1 downto 0);
        i_mem_data      : in std_logic_vector(7 downto 0);

        o_done     : out std_logic;
        o_task_id  : out std_logic_vector(5 downto 0);
        o_mem_addr : out std_logic_vector(15 downto 0);
        o_mem_data : out std_logic_vector(7 downto 0);
        o_mem_we   : out std_logic;
        o_mem_en   : out std_logic;

        -- counter interface
        i_counter_done  : in std_logic;
        i_counter_index : in unsigned(15 downto 0);

        o_counter_en    : out std_logic;
        o_counter_rst   : out std_logic;
        o_num_elements  : out unsigned(7 downto 0);
        o_sel_op        : out std_logic_vector(1 downto 0)
    );
end component fsm;

signal counter_en       : std_logic;    
signal counter_index    : unsigned(15 downto 0);
signal counter_done     : std_logic;
signal counter_rst      : std_logic;
signal num_elements     : unsigned(7 downto 0);
signal sel_op           : std_logic_vector(1 downto 0);

begin

    counter_instance : counter port map(
        i_clk => i_clk,
        i_init => counter_rst,
        i_en => counter_en,
        i_op => sel_op,
        i_num_elements => num_elements,
        o_index_address => counter_index,
        o_limit_reached => counter_done
    );
    
    fsm_instance : fsm port map(
        -- clock and reset
        i_clk => i_clk,
        i_rst => i_rst,
    
        -- memory interface
        i_start  => i_start,
        i_task_id  => i_task_id,
        i_task_priority => i_task_priority, 
        i_op => i_op,
        i_mem_data => i_mem_data,

        o_done => o_done,
        o_task_id => o_task_id,
        o_mem_addr => o_mem_addr,
        o_mem_data => o_mem_data,
        o_mem_we => o_mem_we,
        o_mem_en => o_mem_en,

        -- counter interface
        i_counter_done => counter_done,
        i_counter_index => counter_index,

        o_counter_en => counter_en,
        o_counter_rst => counter_rst,
        o_num_elements => num_elements,
        o_sel_op => sel_op
    );

end architecture project_arch;

-- ***************************************************************************************************************************************************
