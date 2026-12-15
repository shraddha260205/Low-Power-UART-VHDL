library IEEE;                          -- load the IEEE library
use IEEE.STD_LOGIC_1164.ALL;           -- gives us std_logic and std_logic_vector
 
entity uart_tx_lp is
    generic (
        CLKS_PER_BIT : integer := 868                  -- clock cycles for one UART bit
    );
    port (
        clk      : in  std_logic;                      -- system clock
        rst      : in  std_logic;                      -- synchronous reset, '1' = reset
        tx_start : in  std_logic;                      -- pulse '1' for one clock to send tx_data
        tx_data  : in  std_logic_vector(7 downto 0);   -- byte to send
        tx       : out std_logic;                      -- serial output (idle = '1')
        tx_busy  : out std_logic;                      -- '1' while sending
        tx_done  : out std_logic;                      -- 1-clock pulse when byte is finished
        clk_en   : out std_logic                       -- shows when the clock gate is open (for monitoring)
    );
end uart_tx_lp;
 
architecture Behavioral of uart_tx_lp is
 
    -- 10-bit frame: bit 0 = start bit, bits 8..1 = data (LSB first), bit 9 = stop bit
    signal shift_reg : std_logic_vector(9 downto 0) := (others => '1'); -- all ones = idle line
    signal clk_cnt   : integer range 0 to CLKS_PER_BIT - 1 := 0;        -- clocks inside one bit
    signal bit_cnt   : integer range 0 to 9 := 0;                       -- finished bits (0..9)
    signal active    : std_logic := '0';    -- '1' while a frame is being sent
    signal done_reg  : std_logic := '0';    -- done pulse
    signal gate_en   : std_logic;           -- clock gate enable
 
begin
 
    -- The gate opens only when there is work to do:
    --   a frame is running, or a new start request arrives, or the done pulse must be cleared
    gate_en <= active or tx_start or done_reg;
 
    -- Output connections
    clk_en  <= gate_en;
    tx      <= shift_reg(0);                -- the line is just the lowest bit of the shift register
    tx_busy <= active;
    tx_done <= done_reg;
 
    process(clk)
    begin
        if rising_edge(clk) then
 
            if rst = '1' then                           -- reset (always works)
                shift_reg <= (others => '1');           -- line idles high
                clk_cnt   <= 0;
                bit_cnt   <= 0;
                active    <= '0';
                done_reg  <= '0';
 
            elsif gate_en = '1' then                    -- everything below runs ONLY when gate is open
 
                done_reg <= '0';                        -- done pulse lasts one clock
 
                if active = '0' then
                    -- IDLE but gate is open, so tx_start (or done clear) caused it
                    if tx_start = '1' then
                        shift_reg <= '1' & tx_data & '0';  -- load frame: stop, data, start
                        clk_cnt   <= 0;                    -- start timing the first bit
                        bit_cnt   <= 0;
                        active    <= '1';                  -- start bit is already on the line (bit 0 = '0')
                    end if;
 
                else
                    -- SENDING: count clocks, and every CLKS_PER_BIT clocks move to the next bit
                    if clk_cnt = CLKS_PER_BIT - 1 then
                        clk_cnt   <= 0;
                        shift_reg <= '1' & shift_reg(9 downto 1);  -- shift right, fill with '1'
                        if bit_cnt = 9 then                        -- the stop bit just finished
                            bit_cnt  <= 0;
                            active   <= '0';                       -- close the gate next clock
                            done_reg <= '1';                       -- tell the outside world
                        else
                            bit_cnt <= bit_cnt + 1;
                        end if;
                    else
                        clk_cnt <= clk_cnt + 1;
                    end if;
                end if;
 
            end if;
        end if;
    end process;
 
end Behavioral;

