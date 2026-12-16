library IEEE;                          -- load the IEEE library
use IEEE.STD_LOGIC_1164.ALL;           -- gives us std_logic and std_logic_vector
 
entity uart_rx_simple is
    generic (
        CLKS_PER_BIT : integer := 868                  -- clock cycles for one UART bit
    );
    port (
        clk       : in  std_logic;                     -- system clock
        rst       : in  std_logic;                     -- synchronous reset, '1' = reset
        rx        : in  std_logic;                     -- serial input (idle = '1')
        rx_data   : out std_logic_vector(7 downto 0);  -- received byte
        rx_valid  : out std_logic;                     -- 1-clock pulse: rx_data holds a new good byte
        frame_err : out std_logic                      -- 1-clock pulse: stop bit was not '1'
    );
end uart_rx_simple;
 
architecture Behavioral of uart_rx_simple is
 
    -- WAIT_LINE is used after a framing error: wait until the line is high again
    type state_type is (IDLE, START_BIT, DATA_BITS, STOP_BIT, WAIT_LINE);
    signal state     : state_type := IDLE;             -- current state
 
    signal rx_meta   : std_logic := '1';               -- first synchronizer flip-flop
    signal rx_sync   : std_logic := '1';               -- second flip-flop (safe to use)
    signal clk_cnt   : integer range 0 to CLKS_PER_BIT - 1 := 0;  -- counts clocks inside one bit
    signal bit_idx   : integer range 0 to 7 := 0;                 -- which data bit we are receiving
    signal data_reg  : std_logic_vector(7 downto 0) := (others => '0'); -- collects incoming bits
    signal out_reg   : std_logic_vector(7 downto 0) := (others => '0'); -- holds finished byte
    signal valid_reg : std_logic := '0';
    signal err_reg   : std_logic := '0';
 
begin
 
    -- Connect internal signals to the output ports
    rx_data   <= out_reg;
    rx_valid  <= valid_reg;
    frame_err <= err_reg;
 
    process(clk)
    begin
        if rising_edge(clk) then
 
            -- Two flip-flops in a row: rx comes from outside and is not aligned
            -- with our clock, so this avoids metastability problems.
            rx_meta <= rx;
            rx_sync <= rx_meta;
 
            valid_reg <= '0';               -- default: pulses last 1 clock only
            err_reg   <= '0';
 
            if rst = '1' then               -- reset everything
                state   <= IDLE;
                clk_cnt <= 0;
                bit_idx <= 0;
                data_reg <= (others => '0');
                out_reg  <= (others => '0');
 
            else
                case state is
 
                    -- IDLE: wait for the line to fall (start bit begins)
                    when IDLE =>
                        clk_cnt <= 0;
                        bit_idx <= 0;
                        if rx_sync = '0' then
                            state <= START_BIT;
                        end if;
 
                    -- START_BIT: wait half a bit, then check the line is still low
                    when START_BIT =>
                        if clk_cnt = (CLKS_PER_BIT - 1) / 2 then
                            if rx_sync = '0' then       -- real start bit
                                clk_cnt <= 0;           -- restart counting from the middle
                                state   <= DATA_BITS;
                            else                        -- it was only a glitch
                                state <= IDLE;
                            end if;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;
 
                    -- DATA_BITS: a full bit time after the last sample we are in the
                    -- middle of the next bit, so sample it
                    when DATA_BITS =>
                        if clk_cnt = CLKS_PER_BIT - 1 then
                            clk_cnt <= 0;
                            data_reg(bit_idx) <= rx_sync;   -- store bit (first bit = LSB = position 0)
                            if bit_idx = 7 then             -- got all 8 bits
                                bit_idx <= 0;
                                state   <= STOP_BIT;
                            else
                                bit_idx <= bit_idx + 1;
                            end if;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;
 
                    -- STOP_BIT: sample the middle of the stop bit; it must be '1'
                    when STOP_BIT =>
                        if clk_cnt = CLKS_PER_BIT - 1 then
                            clk_cnt <= 0;
                            if rx_sync = '1' then
                                out_reg   <= data_reg;      -- good frame: publish the byte
                                valid_reg <= '1';
                                state     <= IDLE;
                            else
                                err_reg <= '1';             -- stop bit was low: framing error
                                state   <= WAIT_LINE;
                            end if;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;
 
                    -- WAIT_LINE: after an error, wait until the line is high again,
                    -- so a low stop bit is not mistaken for a new start bit
                    when WAIT_LINE =>
                        if rx_sync = '1' then
                            state <= IDLE;
                        end if;
 
                end case;
            end if;
        end if;
    end process;
 
end Behavioral;
