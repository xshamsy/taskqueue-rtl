library ieee;
use ieee.std_logic_1164.all;

entity OP00 is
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
end entity;

architecture fsm_arch of fsm is
    type S is (PRONTO, OPERAZ, FINE, S0, S1, S2, S3, S4);
    signal curr_state : S;
    signal numElementi : std_logic_vector(7 downto 0) ;  

begin

    fsm : process(clock, reset)
    begin
        if(reset='1') then 
            o_done = '1';
            o_mem_en = '1';
            o_mem_we = '1';
            curr_state <= FINE;

        elsif(clock'event and clock='1') then
            

            if(curr_state = FINE and start = 0) then 
                o_done = '0';
                curr_state <= PRONTO;
            elsif(curr_state = PRONTO and start=1) then 
                o_done = '0';
                curr_state <= OPERAZ;
            elsif(curr_state = OPERAZ and (op=00 or op=01 or op=11)) then 
                o_mem_en='1';
                o_mem_addr="000000";
                save_en='1';
                curr_state = SALVA;

            elsif(curr_state = OPERAZ and op=11) then 
                o_mem_en='1';
                o_mem_we='1';
                o_done='1'; 
                curr_state <= WAIT;

            elsif(curr_state = WAIT)
                o_mem_data <= data_out;
                o_mem_addr <= addr_out;

            elsif(curr_state = SALVA) then 
                if(numElementi = 0)
                    if(op=00 or op=01) then 
                        o_done <= '1';
                        curr_state <= FINE;
                    elsif(op=10)
                elsif(op='00')
                    o_mem_en='1';
                    o_mem_we='1';
                    inc_en='1';
                    inc_count_en='1';
                    curr_state <= NEXT;
                elsif(op='01')
                    o_mem_en <='1';
                    o_mem_we <='0';
                    curr_state <= NEXT;
                elsif(op='10')
                    o_mem_en = '1';
                    o_mem_we = '1';
                    inc_en =


                elsif(op='10')
            
            elsif(curr_state = S4 and start=1) then curr_state <= FINE;
            end if;
        end if;
    end process;


    -- counter
    entity counter is
        port(clock, RST, op, en) : in std_logic;
        Q : out std_logic_vector(3 downto 0);
        FINE : out std_logic);
    end counter;

    architecture behavioral of count_4_r is
        signal count : std_logic_vector(3 downto 0);
        begin
        process (clock, RST)
            begin
                if (RST = '1') then
                    if(op="00")
                        count <= "0001";
                    elsif(op=01)
                        count <= "0001";
                    elsif(op="10")
                        count <= numElementi;
                elsif (CLK'event and (CLK = '1') and (en = '1')) then
                    if(op="00")
                        count <= count + "0001";
                    else 
                        count <= count - "0001"
                end if;
            end process;

        FINE <= '1' when count = numElementi and en = '1' else '0';
        Q <= count;
    end behavioral;


    address_to_read : process(clock, reset)
    begin
        if(reset='1') then address_out='00000';
        elsif(clock'event and clock='1') then
            address_to_read <= o_mem_address <= countr;

    data_to_read : process(clock, reset)
        if(reset='1') then address_out='00000';
        elsif(clock'event and clock='1') then
            data_to_read <= i_mem_data;
        
    


    if(sel=00)
        address_to_write <= address_to_read;
        data_to_write <= data_to_read + 1;

    elsif(sel=01)
        address_to_write <= countr - 1;
        data_to_write <= data_to_read;

    elsif(sel=10)
        address_to_write <= countr + 1;
        data_to_write <= data_to_read;

    elsif(sel=11)
        address_to_write <= "0000000";
        data_to_write <= "0000000";





    op00 : process(clock, reset)
    begin
        if (reset='1') then
            curr_state <= S0;

        elsif (clock'event and clock='1') then
            if(op="00")
            -- richiedo il primo elemento per capire quanti numeri sono
            elsif (curr_state <= NUM) then
                o_mem_en <= '1';
                o_mem_addr <= "00000000";
                if(op="11")
                    o_mem_we <= '1';
                    o_mem_data <= "000000";
                    curr_state <= FINE;
                else
                    curr_state <= CONTROLLO_NULLITA

            elsif(curr_state <= CONTROLLO_NULLITA) then
                numElementi <= i_mem_data ;
                if(numElementi <= "00000")
                    if(op<="10")
                        o_mem_we <= '1';
                        o_mem_data <= "00001";
                        o_mem_addr <= "000001";

                        curr_state <= FINE;
                    elsif(op<="01")
                        o_task_id <= "00000";
                        curr_state <= FINE;
                    else 
                        curr_state <= FINE;
                elsif(op<="01")
                    curr_state <= ESTRAZIONE;
                else
                    curr_state <= LEGGO;                        
                
            elsif(curr_state <= FINE)
                if(op<="10")
                    o_mem_we <= 1
                
                o_mem_we <= '0';
                o_mem_en <= '0';
            
            elsif(curr_state <= LEGGO)
                
                



            
            elsif(curr_state <= FINE)
                save_en <= '0';
                if((countr >= numElementi and op=00) or (countr >= numElementi-1 and op=01)) then
                    load_min <= '0';
                    curr_state <= FINE;
                else 
                    o_mem_address <= countr;
                    curr_state <= LEGGI;
            elsif(curr_state <= LEGGI)                    
                if(op=00) then
                    if(i_mem_data(1 downto 0)='11') then
                        inc = '0';
                        o_mem_we = '0';
                        o_mem_en = '0';
                        curr_state <= FINE;
                    else 
                        o_mem_we = '1';
                        o_mem_addr = countr;
                        o_mem_data = i_mem_data + 1;
                        inc = '1';
                        curr_state <= CONTROLLO;
                if(op=01) then 
                    o_mem_addr <= countr-1;
                    o_mem_data <= i_mem_data;
                    curr_state <= CONTROLLO;
                


                

            -- leggo e salvo il dato del primo elemento
            elsif (curr_state = S1) then
                numElementi <= i_mem_data;
                curr_state <= S2;

            -- se non ho finito di leggere l'array incremendo l'indirizzo da richiedere
            elsif (curr_state = S2)
              if(to_integer(unsigned(o_mem_addr)) < to_integer(unsigned(numElementi))) then
                o_mem_addr <= o_mem_addr + 1;
                curr_state <= S3;
              elsif(to_integer(unsigned(o_mem_addr)) = to_integer(unsigned(numElementi))) then
                o_mem_en <= '0'
                o_mem_we <= '0'
                curr_state <= S4
              end if;                

            -- leggo il dato dell'indirizzo che ho chiesto e gli chiedo di modificarlo
            elsif (curr_state = S3) then
                o_mem_we <= '1';
                o_mem_data <= i_mem_data + 1;
                curr_state <= S2;            
            end if;
        end if;
    end process;

end architecture;



        

    op00 : process(clock, reset)
    begin
        if (reset='1') then
            curr_state <= S0;

        elsif (clock'event and clock='1') then

            -- richiedo il primo elemento per capire quanti numeri sono
            if (curr_state = S0) then
                o_mem_en <= '1';
                o_mem_addr <= "00000000";
                save_en <= S1;

            -- leggo e salvo il dato del primo elemento
            elsif (curr_state = S1) then
                numElementi <= i_mem_data;
                curr_state <= S2;

            -- se non ho finito di leggere l'array incremendo l'indirizzo da richiedere
            elsif (curr_state = S2)
              if(to_integer(unsigned(o_mem_addr)) < to_integer(unsigned(numElementi))) then
                o_mem_addr <= o_mem_addr + 1;
                curr_state <= S3;
              elsif(to_integer(unsigned(o_mem_addr)) = to_integer(unsigned(numElementi))) then
                o_mem_en <= '0'
                o_mem_we <= '0'
                curr_state <= S4
              end if;                

            -- leggo il dato dell'indirizzo che ho chiesto e gli chiedo di modificarlo
            elsif (curr_state = S3) then
                o_mem_we <= '1';
                o_mem_data <= i_mem_data + 1;
                curr_state <= S2;            
            end if;
        end if;
    end process;

end architecture;
