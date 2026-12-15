library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity uart_top_simple is
    generic (
        CLKS_PER_BIT : integer := 868;
        LOOPBACK     : boolean := true
    );
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;

        tx_start  : in  std_logic;
        tx_data   : in  std_logic_vector(7 downto 0);

        tx        : out std_logic;
        tx_busy   : out std_logic;
        tx_done   : out std_logic;

        rx        : in  std_logic;
        rx_data   : out std_logic_vector(7 downto 0);
        rx_valid  : out std_logic;
        frame_err : out std_logic;

        rx_active : out std_logic
    );
end uart_top_simple;

architecture Structural of uart_top_simple is

    signal tx_line : std_logic;
    signal rx_line : std_logic;

begin

    u_tx : entity work.uart_tx_simple
        generic map (
            CLKS_PER_BIT => CLKS_PER_BIT
        )
        port map (
            clk      => clk,
            rst      => rst,
            tx_start => tx_start,
            tx_data  => tx_data,
            tx       => tx_line,
            tx_busy  => tx_busy,
            tx_done  => tx_done
        );

    tx <= tx_line;

    rx_line <= tx_line when LOOPBACK else rx;

    u_rx : entity work.uart_rx_simple
        generic map (
            CLKS_PER_BIT => CLKS_PER_BIT
        )
        port map (
            clk       => clk,
            rst       => rst,
            rx        => rx_line,
            rx_data   => rx_data,
            rx_valid  => rx_valid,
            frame_err => frame_err,
            rx_active => rx_active
        );

end Structural;
