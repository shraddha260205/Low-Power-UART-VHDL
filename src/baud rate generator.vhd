library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
 
entity baud_gen is
    generic (
        CLK_FREQ   : integer := 100_000_000;  -- Basys3/Nexys board clock (Hz)
        BAUD_RATE  : integer := 9600;         -- Required UART speed (bits/s)
        OVERSAMPLE : integer := 16            -- Receiver samples 16 times per bit
    );
    port (
        clk       : in  std_logic;            -- system clock
        rst       : in  std_logic;            -- synchronous reset, active high
        en        : in  std_logic;            -- enable (low-power control)
        tick_16x  : out std_logic;            -- 1-clock pulse, 16 x baud
        tick_baud : out std_logic             -- 1-clock pulse, 1 x baud
    );
end baud_gen;
 
architecture rtl of baud_gen is
 
    -- Number of system clocks between two 16x ticks
    constant DIV_16X : integer := CLK_FREQ / (BAUD_RATE * OVERSAMPLE);
 
    signal cnt      : integer range 0 to DIV_16X - 1    := 0;  -- clock counter
    signal os_cnt   : integer range 0 to OVERSAMPLE - 1 := 0;  -- counts 16x ticks
    signal tick16_r : std_logic := '0';
    signal tickb_r  : std_logic := '0';
 
begin
 
    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                cnt      <= 0;
                os_cnt   <= 0;
                tick16_r <= '0';
                tickb_r  <= '0';
 
            elsif en = '0' then
                -- Sleep mode: counters stop and outputs stay low
                cnt      <= 0;
                os_cnt   <= 0;
                tick16_r <= '0';
                tickb_r  <= '0';
 
            else
                -- Default: no tick in this clock
                tick16_r <= '0';
                tickb_r  <= '0';
 
                if cnt = DIV_16X - 1 then
                    cnt      <= 0;
                    tick16_r <= '1';                 -- 16x tick
 
                    if os_cnt = OVERSAMPLE - 1 then
                        os_cnt  <= 0;
                        tickb_r <= '1';              -- baud tick
                    else
                        os_cnt <= os_cnt + 1;
                    end if;
                else
                    cnt <= cnt + 1;
                end if;
            end if;
        end if;
    end process;
 
    tick_16x  <= tick16_r;
    tick_baud <= tickb_r;
 
end rtl;
