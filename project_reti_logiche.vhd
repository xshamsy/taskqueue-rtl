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

architecture project_reti_logiche of project_reti_logiche is 
     
    component counter is
        port( 
            i_clk, i_init, i_en : in std_logic;
            i_op : in std_logic_vector (1 downto 0);
            i_num_elements : in unsigned(7 downto 0);
            o_index_address : out unsigned(15 downto 0);
            o_limit_reached : out std_logic
        );
    end component;

    signal num_state : std_logic_vector(1 to 4);
    signal counter_en : std_logic;    
    signal counter_index : unsigned(15 downto 0);
    signal counter_done : std_logic;
    signal counter_rst : std_logic;
    signal num_elements : unsigned(7 downto 0);
    signal task_to_add : std_logic_vector(7 downto 0);
    signal insert_en : std_logic;
    signal op_buffer : std_logic_vector(1 downto 0);

    type S is (INIT_MEM, IDLE, EXECUTE, SET_NUM_ELEMS, RESET_CNT, READ, WRITE, WAIT_DONE, DONE);
    signal curr_state : S;

begin

    contatore : counter
    port map(
        i_clk, counter_rst, counter_en, op_buffer, num_elements, counter_index, counter_done
    );

    task_to_add <= i_task_id & i_task_priority;
    insert_en <= '1' when op_buffer = "10" and (unsigned(i_task_priority) >= unsigned(i_mem_data(1 downto 0)) or counter_done = '1') else '0';

    sequential_process : process(i_clk, i_rst)
    begin
        if(i_rst = '1') then
            curr_state <= INIT_MEM;
            num_elements <= (others => '0');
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
                            num_elements <= unsigned(i_mem_data);
                            if(i_mem_data = x"00") then 
                                curr_state <= WAIT_DONE;
                            else
                                curr_state <= RESET_CNT;
                            end if;
                        when "01" => 
                            if(i_mem_data = x"00") then 
                                o_task_id <= (others => '0');
                                num_elements <= (others => '0');
                                curr_state <= WAIT_DONE;
                            else
                                num_elements <= unsigned(i_mem_data) - 1;
                                curr_state <= RESET_CNT;
                            end if;
                        when "10" =>
                            if(i_mem_data = "00111111") then
                                curr_state <= WAIT_DONE;
                            else
                                num_elements <= unsigned(i_mem_data) + 1;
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
                            if(i_mem_data(1 downto 0) = "11" or counter_done = '1') then
                                curr_state <= WAIT_DONE;
                            else 
                                curr_state <= READ;
                            end if;
                        when "01" =>
                        
                            if(counter_index = 1) then
                                o_task_id <= i_mem_data(7 downto 2);
                            end if;

                            if(counter_done = '1') then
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
                    num_elements <= (others => '0');
                    if i_start = '0' then
                        curr_state <= IDLE;
                    end if;
            end case; 
        end if;
    end process;
    

    combinatorial_process : process(curr_state, op_buffer, i_mem_data, counter_index, task_to_add, insert_en)    
    begin 
        o_mem_en <= '0';
        o_mem_we <= '0';
        o_mem_addr <= (others => '0');
        o_mem_data <= (others => '0');
        o_done <= '0';
        counter_rst <= '0';
        counter_en <= '0';

        case curr_state is
            when INIT_MEM =>
                o_mem_en <= '1';
                o_mem_we <= '1';
                o_done <='1';
                counter_rst <= '1';

            when IDLE => null;
                
            when EXECUTE =>
                o_mem_en <= '1';
                if (op_buffer = "11") then
                    o_mem_we <= '1';
                end if;
                
            when SET_NUM_ELEMS =>
                o_mem_en <= '1';
                if(op_buffer = "01" and i_mem_data /= "00000000") then 
                    o_mem_we <= '1';
                    o_mem_data <= std_logic_vector(unsigned(i_mem_data) - 1);
                elsif(op_buffer = "10" and i_mem_data /= "00111111") then 
                    o_mem_we <= '1';
                    o_mem_data <= std_logic_vector(unsigned(i_mem_data) + 1);
                end if;
                 
            
            when RESET_CNT => 
                counter_rst <= '1';

            when READ =>
                o_mem_en <= '1';
                o_mem_addr <= std_logic_vector(counter_index);
                
            when WRITE => 
                counter_en <= '1';
                o_mem_en <= '1';
                o_mem_we <= '1';

                case op_buffer is
                    when "00" =>
                        if(i_mem_data(1 downto 0) /= "11") then
                            o_mem_addr <= std_logic_vector(counter_index);
                            o_mem_data <= std_logic_vector(unsigned(i_mem_data) + 1);
                        else
                            o_mem_addr <= std_logic_vector(counter_index);
                            o_mem_data <= i_mem_data;
                        end if;
                        
                    when "01" =>
                        if(counter_index /= 1) then
                            o_mem_addr <= std_logic_vector(counter_index - 1);
                            o_mem_data <= i_mem_data;
                        else 
                            o_mem_we <= '0';
                        end if;
                        
                    when "10" =>
                        o_mem_addr <= std_logic_vector(counter_index + 1);
                        if(counter_index = 0 or insert_en = '1') then
                            o_mem_data <= task_to_add;
                        else  
                            o_mem_data <= i_mem_data;
                        end if;   
                    when others =>
                end case;
            
            when WAIT_DONE => null;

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
end project_reti_logiche;