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
            clk, rst, en : in std_logic;
            op : in std_logic_vector (1 downto 0);
            index : out unsigned(15 downto 0);
            num : in unsigned(7 downto 0);
            fine_conteggio : out std_logic
        );
    end component;
    signal num_state : std_logic_vector(1 to 4);

    signal counter_en : std_logic;
    signal counter_index : unsigned(15 downto 0);
    signal counter_fine : std_logic;
    signal counter_rst : std_logic;
    

    signal numElementi : unsigned(7 downto 0);
    
    type S is (INIT_MEMORIA, PRONTO, OPERAZ, INIT_NUMELEMENTI, ESTRAZIONE, INIT_CONTATORE, LEGGO, SCRIVO, ATTESA_FINE, FINE);
    signal curr_state : S;

begin
    contatore : counter
    port map(
        i_clk, counter_rst, counter_en, i_op, counter_index, numElementi, counter_fine
    );

    state_proc : process(i_clk, i_rst)
    begin
        if(i_rst = '1') then
            curr_state <= INIT_MEMORIA;
            numElementi <= (others => '0');
            o_task_id <= (others => '0');
        elsif (i_clk'event and i_clk='1') then
           case curr_state is 
                when INIT_MEMORIA => 
                    if(unsigned(i_mem_data) = x"00") then
                        curr_state <= PRONTO;
                    end if;    
                                         
                when PRONTO =>
                    if(i_start = '1') then
                        curr_state <= OPERAZ;
                    end if;
                    
                when OPERAZ =>
                    if (i_op = "11") then
                        curr_state <= ATTESA_FINE;
                    else
                        curr_state <= INIT_NUMELEMENTI;
                    end if;
                    
                when INIT_NUMELEMENTI =>
                    if(unsigned(i_mem_data) = x"00") then 
                        case i_op is 
                            when "00" =>
                                numElementi <= unsigned(i_mem_data);
                                curr_state <= ATTESA_FINE;
                            when "01" =>
                                o_task_id <= (others => '0');
                                numElementi <= unsigned(i_mem_data);
                                curr_state <= ATTESA_FINE;
                            when "10" =>
                                numElementi <= unsigned(i_mem_data) + 1;
                                curr_state <= SCRIVO;
                            when others =>
                        end case;
                    else
                        case i_op is 
                            when "00" => 
                                numElementi <= unsigned(i_mem_data);
                                curr_state <= INIT_CONTATORE;
                            when "01" => 
                                numElementi <= unsigned(i_mem_data) - 1;
                                curr_state <= ESTRAZIONE;
                            when "10" => 
                                if(unsigned(i_mem_data) = "11111111") then
                                    curr_state <= ATTESA_FINE;
                                else
                                    numElementi <= unsigned(i_mem_data) + 1;
                                    curr_state <= INIT_CONTATORE;
                                end if;
                            when others =>
                        end case;
                    end if;
                    
                when ESTRAZIONE =>
                    curr_state <= INIT_CONTATORE;
                    
                when INIT_CONTATORE =>
                    if(i_op = "01") then
                        o_task_id <= i_mem_data(7 downto 2);
                    end if;
                    curr_state <= LEGGO;

                when LEGGO =>
                    curr_state <= SCRIVO;
                    
                when SCRIVO =>
                    case i_op is
                        when "00" =>
                            if(unsigned(i_mem_data(1 downto 0)) < 3 and counter_fine = '0') then
                                curr_state <= LEGGO;
                            else 
                                curr_state <= ATTESA_FINE;
                            end if;
                        when "01" =>
                            if counter_fine = '1' then
                                curr_state <= ATTESA_FINE;
                            else 
                                curr_state <= LEGGO;
                            end if;
                        when "10" =>
                            if(numElementi = x"01" or counter_fine = '1' or unsigned(i_task_priority) >= unsigned(i_mem_data(1 downto 0))) then
                                curr_state <= ATTESA_FINE;
                            else  
                                curr_state <= LEGGO;
                            end if;   
                        when others =>
                    end case;
                    
                when ATTESA_FINE => 
                    curr_state <= FINE;
                when FINE => 
                    numElementi <= (others => '0');
                    if i_start = '0' then
                        curr_state <= PRONTO;
                    end if;
            end case; 
        end if;
    end process;

    output_proc : process(curr_state, i_op, i_mem_data, counter_index, numElementi, i_task_id, i_task_priority, counter_fine)    
    begin 
        o_mem_en <= '0';
        o_mem_we <= '0';
        o_mem_addr <= (others => '0');
        o_mem_data <= (others => '0');
        o_done <= '0';
        counter_rst <= '0';
        counter_en <= '0';


        case curr_state is
            when INIT_MEMORIA =>
                o_mem_en <= '1';
                o_mem_we <= '1';
                o_done <='1';
                counter_rst <= '1';

            when ATTESA_FINE => null;

            when PRONTO => null;
                
            when OPERAZ =>
                o_mem_en <= '1';
                if (i_op = "11") then
                    o_mem_we <= '1';
                end if;
                
            when INIT_NUMELEMENTI =>
                o_mem_en <= '1';
                if(unsigned(i_mem_data) = x"00") then
                    if(i_op = "10") then
                        o_mem_we <= '1';
                        o_mem_data <= x"01";
                    end if;
                else
                    if(i_op = "01") then 
                        o_mem_we <= '1';
                        o_mem_data <= std_logic_vector(unsigned(i_mem_data) - 1);
                    elsif(i_op = "10") then 
                        o_mem_we <= '1';
                        o_mem_data <= std_logic_vector(unsigned(i_mem_data) + 1);
                    end if;
                end if;     
                
            when ESTRAZIONE =>
                o_mem_en <= '1';
                o_mem_addr <= x"0001";      
                
            when INIT_CONTATORE =>
                counter_rst <= '1';

            when LEGGO =>
                o_mem_en <= '1';
                o_mem_addr <= std_logic_vector(counter_index);
                
            when SCRIVO => 
                counter_en <= '1';
                o_mem_en <= '1';
                case i_op is
                when "00" =>
                    if(unsigned(i_mem_data(1 downto 0)) < 3) then
                        o_mem_we <= '1';
                        o_mem_addr <= std_logic_vector(counter_index);
                        o_mem_data <= std_logic_vector(unsigned(i_mem_data) + 1);
                    end if;
                    
                when "01" =>
                    o_mem_we <= '1';
                    o_mem_addr <= std_logic_vector(counter_index - 1);
                    o_mem_data <= i_mem_data;
                    
                when "10" =>
                    if(numElementi = x"01") then
                        o_mem_we <= '1';
                        o_mem_addr <= x"0001";
                        o_mem_data <= i_task_id & i_task_priority;
                    else
                        o_mem_we <= '1';
                        o_mem_addr <= std_logic_vector(counter_index + 1);
                        if(counter_fine = '1' or unsigned(i_task_priority) >= unsigned(i_mem_data(1 downto 0))) then
                            o_mem_data <= i_task_id & i_task_priority;
                        else  
                            o_mem_data <= i_mem_data;
                        end if;   
                    end if;  
                when others =>
                end case;
                
            when FINE => 
                o_done<='1';
        end case;
    end process;

    process(curr_state)
    begin
        case curr_state is
            when INIT_MEMORIA => num_state <= "0000"; -- 0
            when PRONTO => num_state <= "0001"; -- 1
            when OPERAZ => num_state <= "0010"; -- 2
            when INIT_NUMELEMENTI => num_state <= "0011"; -- 3
            when INIT_CONTATORE => num_state <= "0100"; -- 4
            when ESTRAZIONE => num_state <= "0101"; -- 5
            when LEGGO => num_state <= "0110"; -- 6
            when SCRIVO => num_state <= "0111"; -- 7
            when ATTESA_FINE => num_state <= "1000"; -- 8
            when FINE => num_state <= "1001"; -- 9
        end case;
    end process;
end project_reti_logiche;