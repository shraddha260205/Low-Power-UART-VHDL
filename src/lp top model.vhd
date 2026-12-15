library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
 
entity uart_top_lp is
    generic (
        CLKS_PER_BIT : integer := 868;       -- clock cycles per UART bit
        LOOPBACK     : boolean := true       -- true = connect tx to rx internally
    );
    port (
        clk       : in  std_logic;                     -- system clock
        rst       : in  std_logic;                     -- synchronous reset, '1' = reset
 
        -- transmit side
        tx_start  : in  std_logic;                     -- pulse '1' for one clock to send tx_data
        tx_data   : in  std_logic_vector(7 downto 0);  -- byte to send
        tx        : out std_logic;                     -- serial output pin
        tx_busy   : out std_logic;                     -- '1' while sending
        tx_done   : out std_logic;                     -- 1-clock pulse when sending is finished
 
        -- receive side
        rx        : in  std_logic;                     -- serial input pin (ignored if LOOPBACK = true)
        rx_data   : out std_logic_vector(7 downto 0);  -- received byte
        rx_valid  : out std_logic;                     -- 1-clock pulse: new byte in rx_data
        frame_err : out std_logic;                     -- 1-clock pulse: bad stop bit
 
        -- power monitoring
        tx_clk_en : out std_logic;                     -- transmitter clock gate open
        rx_clk_en : out std_logic                      -- receiver clock gate open
    );
end uart_top_lp;
 
architecture Structural of uart_top_lp is
 
    signal tx_line : std_logic;              -- output of the transmitter
    signal rx_line : std_logic;              -- input of the receiver
 
begin
 
    -- Low-power transmitter
    u_tx : entity work.uart_tx_lp
        generic map (CLKS_PER_BIT => CLKS_PER_BIT)
        port map (
            clk      => clk,
            rst      => rst,
            tx_start => tx_start,
            tx_data  => tx_data,
            tx       => tx_line,
            tx_busy  => tx_busy,
            tx_done  => tx_done,
            clk_en   => tx_clk_en
        );
 
    tx <= tx_line;                           -- send the serial line out of the chip
 
    -- Choose where the receiver gets its input
    rx_line <= tx_line when LOOPBACK else rx;
 
    -- Low-power receiver
    u_rx : entity work.uart_rx_lp
        generic map (CLKS_PER_BIT => CLKS_PER_BIT)
        port map (
            clk       => clk,
            rst       => rst,
            rx        => rx_line,
            rx_data   => rx_data,
            rx_valid  => rx_valid,
            frame_err => frame_err,
            clk_en    => rx_clk_en
        );
 
end Structural;
