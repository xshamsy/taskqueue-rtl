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

    
    -- * Il contatore è un componente che si occupa di incrementare o decrementare l'indice di lettura in memoria, passandolo come index, a seconda dell'operazione (op) da eseguire.
    -- * Se l'operazione è di tipo "00" (incremento della priorità) allora il contatore viene inizializzato (con rst = '1') all'indirizzo 1 e incrementa l'indice ad ogni ciclo di clock, fino a quando non raggiunge la fine del conteggio, ovvero quando l'index è uguale al numero di elementi (num)
    -- * Se l'operazione è di tipo "01" (estrazione del primo elemento) allora il contatore viene inizializzato (con rst = '1') all'indirizzo 2 e incrementa l'indice ad ogni ciclo di clock, fino a quando non raggiunge la fine del conteggio, ovvero quando l'index è uguale al numero di elementi (num) + 1
    -- * Se l'operazione è di tipo "10" (inserimento di un nuovo elemento) allora il contatore viene inizializzato (con rst = '1') al numero di elementi (num) - 1 e decrementa l'indice ad ogni ciclo di clock, fino a quando non raggiunge la fine del conteggio, ovvero quando l'index è uguale a 0
     
    component counter is
        port( 
            i_clk, i_init, i_en : in std_logic;
            i_op : in std_logic_vector (1 downto 0);
            i_num_elements : in unsigned(7 downto 0);
            o_index_address : out unsigned(15 downto 0);
            o_limit_reached : out std_logic
        );
    end component;

    -- Segnale per la rappresentazione dello stato attuale della FSM utilizzato per il debugging
    signal num_state : std_logic_vector(1 to 4);

    
    -- Segnale per attivare il contatore
    signal counter_en : std_logic;    

    -- Segnale che contiene il valore del contatore, ovvero l'indice di lettura in memoria
    signal counter_index : unsigned(15 downto 0);

    -- Segnale che indica la fine del conteggio
    signal counter_done : std_logic;

    -- Segnale per resettare il contatore
    signal counter_rst : std_logic;
    
    -- Segnale che contiene il numero di elementi presenti in memoria
    signal num_elements : unsigned(7 downto 0);

    signal op_buffer : std_logic_vector(1 downto 0);

    signal insert_en : std_logic;
    signal task_to_add : std_logic_vector(7 downto 0);


    type S is (INIT_MEM, IDLE, EXECUTE, SET_NUM_ELEMS, RESET_CNT, READ, WRITE, WAIT_DONE, DONE);
    signal curr_state : S;

begin
    contatore : counter
    port map(
        i_clk, counter_rst, counter_en, op_buffer, num_elements, counter_index, counter_done
    );

    
    -- * Processo sequenziale che gestisce la transizione tra gli stati della FSM, in base agli input (i_op, i_mem_data, i_start, counter_done) e allo stato attuale (curr_state).
    -- * Vengono gestiti i segnali num_elements e o_task_id in un processo sequenziale e non combinatorio perché devono mantenere il loro valore durante più cicli di clock: il primo serve
    -- * al contatore per sapere quando fermarsi, mentre il secondo serve per scrivere in memoria l'id del task estratto che deve essere mantenuto fino alla fine dell'operazione di estrazione.
     

    
    -- * La FSM è composta da 10 stati:
    -- * - INIT_MEM: stato iniziale in cui mi trovo quando i_rst è uguale a '1'. In questo stato aspetto che il dato letto in memoria all'indirizzo 0 sia uguale a 0 (memoria inizializzata) per passare allo stato IDLE. In questo stato resetto il contatore e imposto o_done a '1' per segnalare la fine dell'operazione di inizializzazione della memoria.
    -- * - IDLE: stato in cui mi trovo quando la FSM è pronta ad eseguire un'operazione. Aspetto che i_start sia uguale a '1' per passare allo stato EXECUTE.
    -- * - EXECUTE: stato in cui mi trovo quando i_start è uguale a '1'. Richiedo alla memoria di leggere il dato all'indirizzo 0. Se l'operazione è di tipo "11" scrivo all'indirizzo 0 il valore 0 (resetto la memoria) e passo allo stato WAIT_DONE. Altrimenti passo allo stato SET_NUM_ELEMS.
    -- * - SET_NUM_ELEMS: stato in cui mi trovo quando i_start è uguale a '1' e l'operazione è di tipo "00", "01" o "10". Analizzo il dato dell'indirizzo 0. 
    -- *   se l'operazione è di tipo "00" (incremento della priorità):
    -- *      assegno a num_elements il valore del dato letto in memoria all'indirizzo 0. Se il dato letto in memoria è uguale a 0 allora passo allo stato WAIT_DONE, altrimenti passo allo stato INIT_CNT
    -- *   se l'operazione è di tipo "01" (estrazione del primo elemento):
    -- *      se il dato letto in memoria all'indirizzo 0 è uguale a 0 allora imposto num_elements a 0, inizializzo o_task_id a 0 e passo allo stato WAIT_DONE, altrimenti assegno a num_elements il valore del dato letto in memoria all'indirizzo 0 - 1 e passo allo stato ESTRAZIONE
    -- *   se l'operazione è di tipo "10" (inserimento di un nuovo elemento):
    -- *      se il dato letto in memoria all'indirizzo 0 è uguale a 63 allora passo allo stato WAIT_DONE (non posso inserire un nuovo elemento perché la memoria è piena), altrimenti assegno a num_elements il valore del dato letto in memoria all'indirizzo 0 + 1 e passo allo stato INIT_CNT
    -- * - EXTRACT: stato in cui mi trovo quando i_start è uguale a '1', l'operazione è di tipo "01" e il dato letto in memoria all'indirizzo 0 è diverso da 0. In questo stato richiedo alla memoria di leggere il dato all'indirizzo 1 (il dato da estrarre) e passo allo stato INIT_CNT
    -- * - RESET_CNT: stato in cui mi trovo quando i_start è uguale a '1', l'operazione è di tipo "00", "01" o "10" e il dato letto in memoria all'indirizzo 0 è diverso da 0. In questo stato resetto il contatore e se l'operazione è di tipo "01" (estrazione del primo elemento) allora imposto o_task_id al valore del dato letto in memoria all'indirizzo 1 (l'id del task da estrarre). Passo allo stato READ
    -- * - READ: stato in cui mi trovo quando i_start è uguale a '1', l'operazione è di tipo "00", "01" o "10", il dato letto in memoria all'indirizzo 0 è diverso da 0 e il contatore è stato resettato. In questo stato richiedo alla memoria di leggere il dato all'indirizzo counter_index (l'indice di lettura in memoria) e passo allo stato WRITE
    -- * - WRITE: stato in cui mi trovo quando i_start è uguale a '1', l'operazione è di tipo "00", "01" o "10", il dato letto in memoria all'indirizzo 0 è diverso da 0, il contatore è stato resettato e ho letto il dato all'indirizzo counter_index.
    -- *   Se l'operazione è di tipo "00" (incremento della priorità): se la priorità del dato letto in memoria è minore di 3 allora scrivo nella memoria all'indirizzo counter_index il valore del dato letto in memoria + 1. Se la priorità è minore di 3 e il counter_done è a 0, vado allo stato READ. Se invece la priorià è maggiore o uguale a 3 oppure il counter_done è a 1, vado allo stato WAIT_DONE. 
    -- *   Se l'operazione è di tipo "01" (estrazione del primo elemento): scrivo all'indirizzo counter_index - 1 il valore letto all'indirizzo counter_index. Se il counter_done è a 1 allora vado allo stato WAIT_DONE, altrimenti vado allo stato READ.
    -- *   Se l'operazione è di tipo "10" (inserimento di un nuovo elemento): scrivo all'indirizzo counter_index + 1 il valore i_task_id & i_task_priority e vado allo stato WAIT_DONE se il counter_done è a 1 o se la priorità del dato letto in memoria è maggiore o uguale alla priorità del task da inserire. Altrimenti scrivo all'indirizzo counter_index + 1 il valore letto in memoria e vado allo stato READ.
    -- * - WAIT_DONE: stato in cui mi trovo quando i_start è uguale a '1', l'operazione è di tipo "00", "01" o "10", e ho eseguito tutte le operazioni necessarie per l'operazione richiesta. In questo stato passo allo stato DONE.
    -- * - DONE: stato in cui mi trovo quando i_start è uguale a '1', l'operazione è di tipo "00", "01" o "10", e ho eseguito tutte le operazioni necessarie per l'operazione richiesta. In questo stato imposto num_elements a 0 e aspetto che i_start sia uguale a '0' per passare allo stato PRONTO. Imposto o_done a '1' per segnalare la fine dell'operazione.

    task_to_add <= i_task_id & i_task_priority;
    insert_en <= '1' when op_buffer = "10" and (unsigned(i_task_priority) >= unsigned(i_mem_data(1 downto 0))) else '0';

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
                            if(i_mem_data(1 downto 0) = "11" and counter_done = '0') then
                                curr_state <= READ;
                            else 
                                curr_state <= WAIT_DONE;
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
                            if(counter_done = '1' or insert_en = '1') then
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
    


    combinatorial_process : process(curr_state, op_buffer, i_mem_data, counter_index, insert_en, task_to_add)    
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

            when WAIT_DONE => null;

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