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
        begin
        process (clk)
            begin
                if (clk'event and clk = '0') then

                    if (rst = '1') then
                        fine_conteggio <= '0';
                        case op is
                            when "00" => count <= to_unsigned(1, 16);
                            when "01" => count <= to_unsigned(2, 16);
                            when "10" => count <= resize(num - 1, 16);
                            when others => count <= (others => '0');
                        end case;

                    elsif(en = '1') then
                        if(op="00" or op="01") then
                            count <= count + 1;
                            if(count =resize(num, 16)) then
                                fine_conteggio <= '1';
                            end if;
                        else 
                            count <= count - 1;
                            if(count = to_unsigned(0, 16)) then
                                fine_conteggio <= '1';
                            end if;
                        end if;
                    end if;
                end if;
            end process;

    -- fine_conteggio <= '1' when (
    --    (op = "00" and count = resize(num, 16)) or
    --    (op = "01" and count = resize(num, 16)) or -- num è già la dimensione nuova, quindi andiamo a num+1
    --    (op = "10" and count = to_unsigned(0, 16))
    --) else '0';
      --  fine_conteggio <= '1' when (
   --         (count = resize(num, 16) and (op = "00" or op = "01") and en = '1') or
   --         (op = "10" and en = '1' and count = to_unsigned(0, 16))
    --    ) else '0';

        index <= count;
    end behavioral;
