library IEEE;                          -- load the IEEE library
use IEEE.STD_LOGIC_1164.ALL;           -- gives us std_logic and std_logic_vector
 
entity uart_tx_simple is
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
        tx_done  : out std_logic                       -- 1-clock pulse when byte is finished
    );
end uart_tx_simple;
 
architecture Behavioral of uart_tx_simple is
 
    type state_type is (IDLE, START_BIT, DATA_BITS, STOP_BIT);
    signal state    : state_type := IDLE;              -- current state
 
    signal clk_cnt  : integer range 0 to CLKS_PER_BIT - 1 := 0;  -- counts clocks inside one bit
    signal bit_idx  : integer range 0 to 7 := 0;                 -- which data bit we are sending
    signal data_reg : std_logic_vector(7 downto 0) := (others => '0'); -- copy of the byte being sent
    signal tx_reg   : std_logic := '1';                -- internal tx (line idles high)
    signal busy_reg : std_logic := '0';
    signal done_reg : std_logic := '0';
 
begin
 
    -- Connect internal signals to the output ports
    tx      <= tx_reg;
    tx_busy <= busy_reg;
    tx_done <= done_reg;
 
    process(clk)
    begin
        if rising_edge(clk) then
 
            done_reg <= '0';                -- default: done pulse lasts 1 clock only
 
            if rst = '1' then               -- reset everything
                state    <= IDLE;
                tx_reg   <= '1';
                busy_reg <= '0';
                clk_cnt  <= 0;
                bit_idx  <= 0;
 
            else
                case state is
 
                    -- IDLE: line high, wait for tx_start
                    when IDLE =>
                        tx_reg   <= '1';
                        busy_reg <= '0';
                        clk_cnt  <= 0;
                        bit_idx  <= 0;
                        if tx_start = '1' then
                            data_reg <= tx_data;    -- save the byte
                            busy_reg <= '1';
                            state    <= START_BIT;
                        end if;
 
                    -- START_BIT: line low for CLKS_PER_BIT clocks
                    when START_BIT =>
                        tx_reg <= '0';
                        if clk_cnt = CLKS_PER_BIT - 1 then
                            clk_cnt <= 0;           -- bit time finished
                            state   <= DATA_BITS;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;
 
                    -- DATA_BITS: send data_reg(0) first, then data_reg(1) ... data_reg(7)
                    when DATA_BITS =>
                        tx_reg <= data_reg(bit_idx);
                        if clk_cnt = CLKS_PER_BIT - 1 then
                            clk_cnt <= 0;
                            if bit_idx = 7 then     -- last bit done
                                bit_idx <= 0;
                                state   <= STOP_BIT;
                            else
                                bit_idx <= bit_idx + 1;
                            end if;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;
 
                    -- STOP_BIT: line high for CLKS_PER_BIT clocks, then finish
                    when STOP_BIT =>
                        tx_reg <= '1';
                        if clk_cnt = CLKS_PER_BIT - 1 then
                            clk_cnt  <= 0;
                            done_reg <= '1';        -- byte finished
                            busy_reg <= '0';
                            state    <= IDLE;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;
 
                end case;
            end if;
        end if;
    end process;
 
end Behavioral;
