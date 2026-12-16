# uart_comparison_tb.vhd

```vhdl
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity uart_comparison_tb is
end uart_comparison_tb;

architecture sim of uart_comparison_tb is

    -- Simulation settings
    constant CLK_PERIOD    : time := 10 ns;
    constant CLKS_PER_BIT : integer := 16;

    -- Common input signals
    signal clk      : std_logic := '0';
    signal rst      : std_logic := '1';
    signal tx_start : std_logic := '0';
    signal tx_data  : std_logic_vector(7 downto 0) := (others => '0');
    signal rx_input : std_logic := '1';

    -- Normal UART outputs
    signal normal_tx         : std_logic;
    signal normal_tx_busy   : std_logic;
    signal normal_tx_done   : std_logic;
    signal normal_rx_data   : std_logic_vector(7 downto 0);
    signal normal_rx_valid  : std_logic;
    signal normal_frame_err : std_logic;

    -- Low Power UART outputs
    signal lp_tx         : std_logic;
    signal lp_tx_busy    : std_logic;
    signal lp_tx_done    : std_logic;
    signal lp_rx_data    : std_logic_vector(7 downto 0);
    signal lp_rx_valid   : std_logic;
    signal lp_frame_err  : std_logic;

    -- Low Power monitoring signals
    signal tx_clk_en : std_logic;
    signal rx_clk_en : std_logic;

    signal sim_done : boolean := false;

    -- Activity counters
    signal total_cycles     : integer := 0;
    signal tx_active_cycles : integer := 0;
    signal rx_active_cycles : integer := 0;

    -- Six test bytes
    type byte_array is array (0 to 5) of std_logic_vector(7 downto 0);

    constant TEST_BYTES : byte_array := (
        x"55",
        x"A3",
        x"FF",
        x"00",
        x"3C",
        x"C7"
    );

begin

    ------------------------------------------------
    -- CLOCK GENERATION
    ------------------------------------------------

    clk_gen : process
    begin
        while not sim_done loop
            clk <= '0';
            wait for CLK_PERIOD / 2;

            clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;

        wait;
    end process;

    ------------------------------------------------
    -- NORMAL UART
    ------------------------------------------------

    normal_uart : entity work.uart_top_simple
        generic map (
            CLKS_PER_BIT => CLKS_PER_BIT,
            LOOPBACK     => true
        )
        port map (
            clk       => clk,
            rst       => rst,
            tx_start  => tx_start,
            tx_data   => tx_data,
            tx        => normal_tx,
            tx_busy   => normal_tx_busy,
            tx_done   => normal_tx_done,
            rx        => rx_input,
            rx_data   => normal_rx_data,
            rx_valid  => normal_rx_valid,
            frame_err => normal_frame_err
        );

    ------------------------------------------------
    -- LOW POWER UART
    ------------------------------------------------

    low_power_uart : entity work.uart_top_lp
        generic map (
            CLKS_PER_BIT => CLKS_PER_BIT,
            LOOPBACK     => true
        )
        port map (
            clk       => clk,
            rst       => rst,
            tx_start  => tx_start,
            tx_data   => tx_data,
            tx        => lp_tx,
            tx_busy   => lp_tx_busy,
            tx_done   => lp_tx_done,
            rx        => rx_input,
            rx_data   => lp_rx_data,
            rx_valid  => lp_rx_valid,
            frame_err => lp_frame_err,
            tx_clk_en => tx_clk_en,
            rx_clk_en => rx_clk_en
        );

    ------------------------------------------------
    -- CLOCK ENABLE ACTIVITY MONITOR
    ------------------------------------------------

    activity_monitor : process(clk)
    begin
        if rising_edge(clk) then

            total_cycles <= total_cycles + 1;

            if tx_clk_en = '1' then
                tx_active_cycles <= tx_active_cycles + 1;
            end if;

            if rx_clk_en = '1' then
                rx_active_cycles <= rx_active_cycles + 1;
            end if;

        end if;
    end process;

    ------------------------------------------------
    -- COMPARISON AND TEST PROCESS
    ------------------------------------------------

    stimulus : process

        variable normal_seen : boolean;
        variable lp_seen     : boolean;

        variable normal_frame_seen : boolean;
        variable lp_frame_seen     : boolean;

        variable normal_received : std_logic_vector(7 downto 0);
        variable lp_received     : std_logic_vector(7 downto 0);

    begin

        ------------------------------------------------
        -- STEP 1: RESET
        ------------------------------------------------

        rst      <= '1';
        tx_start <= '0';

        wait for 5 * CLK_PERIOD;

        wait until rising_edge(clk);
        wait for 1 ns;

        rst <= '0';

        wait until rising_edge(clk);

        ------------------------------------------------
        -- STEP 2: SEND SIX BYTES
        ------------------------------------------------

        for i in TEST_BYTES'range loop

            wait until rising_edge(clk);

            tx_data  <= TEST_BYTES(i);
            tx_start <= '1';

            wait until rising_edge(clk);
            wait for 1 ns;

            tx_start <= '0';

            normal_seen := false;
            lp_seen     := false;

            normal_frame_seen := false;
            lp_frame_seen     := false;

            normal_received := (others => '0');
            lp_received     := (others => '0');

            ------------------------------------------------
            -- STEP 3: WAIT FOR BOTH RECEIVERS
            ------------------------------------------------

            for timeout in 0 to (CLKS_PER_BIT * 12 + 30) loop

                wait until rising_edge(clk);
                wait for 1 ns;

                if normal_rx_valid = '1' then
                    normal_received := normal_rx
