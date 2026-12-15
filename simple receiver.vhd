
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity uart_rx_simple is
    generic (
        CLKS_PER_BIT : integer := 868
    );
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        rx        : in  std_logic;
        rx_data   : out std_logic_vector(7 downto 0);
        rx_valid  : out std_logic;
        frame_err : out std_logic;
        rx_active : out std_logic
    );
end uart_rx_simple;

architecture Behavioral of uart_rx_simple is

    type state_type is (IDLE, START_BIT, DATA_BITS, STOP_BIT, WAIT_LINE);
    signal state : state_type := IDLE;

    signal rx_meta   : std_logic := '1';
    signal rx_sync   : std_logic := '1';

    signal clk_cnt   : integer range 0 to CLKS_PER_BIT - 1 := 0;
    signal bit_idx   : integer range 0 to 7 := 0;

    signal data_reg  : std_logic_vector(7 downto 0) := (others => '0');
    signal out_reg   : std_logic_vector(7 downto 0) := (others => '0');

    signal valid_reg : std_logic := '0';
    signal err_reg   : std_logic := '0';

begin

    rx_data   <= out_reg;
    rx_valid  <= valid_reg;
    frame_err <= err_reg;

    -- Receiver activity monitoring
    rx_active <= '1' when
                 (state /= IDLE) or (rx_sync = '0')
                 else '0';

    process(clk)
    begin
        if rising_edge(clk) then

            rx_meta <= rx;
            rx_sync <= rx_meta;

            valid_reg <= '0';
            err_reg   <= '0';

            if rst = '1' then
                state    <= IDLE;
                clk_cnt  <= 0;
                bit_idx  <= 0;
                data_reg <= (others => '0');
                out_reg  <= (others => '0');

            else
                case state is

                    when IDLE =>
                        clk_cnt <= 0;
                        bit_idx <= 0;

                        if rx_sync = '0' then
                            state <= START_BIT;
                        end if;

                    when START_BIT =>
                        if clk_cnt = (CLKS_PER_BIT - 1) / 2 then

                            if rx_sync = '0' then
                                clk_cnt <= 0;
                                state <= DATA_BITS;
                            else
                                state <= IDLE;
                            end if;

                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;

                    when DATA_BITS =>
                        if clk_cnt = CLKS_PER_BIT - 1 then

                            clk_cnt <= 0;
                            data_reg(bit_idx) <= rx_sync;

                            if bit_idx = 7 then
                                bit_idx <= 0;
                                state <= STOP_BIT;
                            else
                                bit_idx <= bit_idx + 1;
                            end if;

                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;

                    when STOP_BIT =>
                        if clk_cnt = CLKS_PER_BIT - 1 then

                            clk_cnt <= 0;

                            if rx_sync = '1' then
                                out_reg <= data_reg;
                                valid_reg <= '1';
                                state <= IDLE;
                            else
                                err_reg <= '1';
                                state <= WAIT_LINE;
                            end if;

                        else
                            clk_cnt <= clk_cnt + 1;
                        end if;

                    when WAIT_LINE =>
                        if rx_sync = '1' then
                            state <= IDLE;
                        end if;

                end case;
            end if;
        end if;
    end process;

end Behavioral;
