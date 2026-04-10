library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity counter is
    port(
        clk, rst, en : in std_logic;
        op : in std_logic_vector (1 downto 0);
        index : out unsigned(15 downto 0);
        num : in unsigned(7 downto 0);
        fine_conteggio : out std_logic
    );
end counter;

architecture behavioral of counter is
    signal count : unsigned(15 downto 0);
    signal initial_value : unsigned(15 downto 0);
    signal target_value : unsigned(15 downto 0);
    signal num_resized : unsigned(15 downto 0);

begin

    num_resized <= resize(num, 16);

    process(op, num_resized)
    begin
        case op is
            when "00" => 
                initial_value <= to_unsigned(1, 16);
                target_value <= num_resized;
            when "01" => 
                initial_value <= to_unsigned(2, 16);
                target_value <= num_resized + 1;
            when "10" => 
                initial_value <= num_resized - 1;
                target_value <= to_unsigned(0, 16);
            when others => 
                initial_value <= (others => '0');
                target_value <= (others => '0');
        end case;
    end process;

    process (clk)
    begin
        if (clk'event and clk='1') then
            if (rst = '1') then
                count <= initial_value;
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
    
    fine_conteggio <= '1' when (rst = '0' and count = target_value) else '0';

end behavioral;