library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity uart_rx_lp is
    generic (
        CLKS_PER_BIT : integer := 868                  -- 100 MHz / 115200 baud
    );
    port (
        clk       : in  STD_LOGIC;                     -- system clock
        rst       : in  STD_LOGIC;                     -- synchronous reset, '1' = reset
        rx        : in  STD_LOGIC;                     -- serial input (idle = '1')
        rx_data   : out STD_LOGIC_VECTOR(7 downto 0);  -- received byte
        rx_valid  : out STD_LOGIC;                     -- 1-clock pulse: new good byte
        frame_err : out STD_LOGIC;                     -- 1-clock pulse: stop bit was not '1'
        clk_en    : out STD_LOGIC                      -- '1' when the gate is open
    );
end uart_rx_lp;

architecture Behavioral of uart_rx_lp is

    type state_type is (IDLE, START_BIT, DATA_BITS, STOP_BIT, WAIT_LINE);
    signal state : state_type := IDLE;

    signal rx_meta : STD_LOGIC := '1';                 -- synchronizer stage 1
    signal rx_sync : STD_LOGIC := '1';                 -- synchronizer stage 2

    signal clk_cnt : integer range 0 to CLKS_PER_BIT-1 := 0;
    signal bit_cnt : integer range 0 to 7 := 0;

    signal shift_reg : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal out_reg   : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');

    signal valid_reg : STD_LOGIC := '0';
    signal err_reg   : STD_LOGIC := '0';

    signal gate_en : STD_LOGIC;

begin

    -- Gate is open only when there is work to do:
    --   * a frame is being received (state /= IDLE), or
    --   * a start bit has just appeared on the synchronized line.
    -- valid/err pulses clear while state = WAIT_LINE, so the gate is
    -- already open for them.
    gate_en <= '1' when (state /= IDLE) or (rx_sync = '0') else '0';

    clk_en    <= gate_en;
    rx_data   <= out_reg;
    rx_valid  <= valid_reg;
    frame_err <= err_reg;

    ----------------------------------------------------------------
    -- Always-on part: 2-flop synchronizer (wakes the receiver up)
    ----------------------------------------------------------------
    sync_proc : process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                rx_meta <= '1';
                rx_sync <= '1';
            else
                rx_meta <= rx;
                rx_sync <= rx_meta;
            end if;
        end if;
    end process;

    ----------------------------------------------------------------
    -- Gated part: receiver FSM, runs only when gate_en = '1'
    ----------------------------------------------------------------
    rx_proc : process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state     <= IDLE;
                clk_cnt   <= 0;
                bit_cnt   <= 0;
                shift_reg <= (others => '0');
                out_reg   <= (others => '0');
                valid_reg <= '0';
                err_reg   <= '0';

            elsif gate_en = '1' then

                -- pulses last exactly one clock
                valid_reg <= '0';
                err_reg   <= '0';

                case state is

                    when IDLE =>
                        clk_cnt <= 0;
                        bit_cnt <= 0;
                        if rx_sync = '0' then                   -- start bit begins
                            state <= START_BIT;
                        end if;

                    when START_BIT =>
                        if clk_cnt = (CLKS_PER_BIT/2) - 1 then  -- middle of start bit
                            clk_cnt <= 0;
                            if rx_sync = '0' then               -- real start bit
                                state   <= DATA_BITS;
                                bit_cnt <= 0;
                            else                                -- glitch, ignore
                                state <= IDLE;
                            end if;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;

                    when DATA_BITS =>
                        if clk_cnt = CLKS_PER_BIT - 1 then      -- middle of data bit
                            clk_cnt   <= 0;
                            shift_reg <= rx_sync & shift_reg(7 downto 1);  -- LSB first
                            if bit_cnt = 7 then
                                bit_cnt <= 0;
                                state   <= STOP_BIT;
                            else
                                bit_cnt <= bit_cnt + 1;
                            end if;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;

                    when STOP_BIT =>
                        if clk_cnt = CLKS_PER_BIT - 1 then      -- middle of stop bit
                            clk_cnt <= 0;
                            if rx_sync = '1' then
                                out_reg   <= shift_reg;         -- good frame
                                valid_reg <= '1';
                            else
                                err_reg   <= '1';               -- framing error
                            end if;
                            state <= WAIT_LINE;
                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;

                    when WAIT_LINE =>                           -- wait for line to return high
                        clk_cnt <= 0;
                        if rx_sync = '1' then
                            state <= IDLE;
                        end if;

                end case;
            end if;
        end if;
    end process;

end Behavioral;
