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

architecture behavioral of counter is
    signal count : unsigned(15 downto 0);
    signal initial_address : unsigned(15 downto 0);
    signal target_address : unsigned(15 downto 0);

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

end behavioral;