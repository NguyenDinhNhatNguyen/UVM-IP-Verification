# UVM-IP-Verification

Author: Nguyen Dinh Nhat Nguyen

UVM testbenches for 29 small IP blocks, with scoreboards, reference models, SVA, functional coverage and bug-injection runs that prove each testbench can fail. Simulated with Questa 10.2c (UVM 1.1d).

The IPs now live in separate repositories, grouped by topic. This repository keeps the index and the history up to the split.

| Repository | IPs | Focus |
|---|---|---|
| [uvm-apb-peripherals](https://github.com/NguyenDinhNhatNguyen/uvm-apb-peripherals) | apb_gpio, apb_intc, apb_pwm, apb_timer, watchdog | APB peripherals with configuration registers and interrupts |
| [uvm-bus-bridges](https://github.com/NguyenDinhNhatNguyen/uvm-bus-bridges) | ahb2apb, apb2wb, axil_regfile | Bus protocols: AHB-Lite, APB, Wishbone, AXI4-Lite |
| [uvm-serial-comm](https://github.com/NguyenDinhNhatNguyen/uvm-serial-comm) | uart_rx, uart_tx, uart_fifo, spi_master, spi_slave, i2c_master | Serial peripherals |
| [uvm-cdc-async](https://github.com/NguyenDinhNhatNguyen/uvm-cdc-async) | async_fifo, cdc_handshake | Clock domain crossing |
| [uvm-fundamentals](https://github.com/NguyenDinhNhatNguyen/uvm-fundamentals) | alu, barrel_shifter, multiplier, divider, crc8, lfsr, ecc_secded, sync_fifo, sync_ram, arbiter, mux, clk_div, debouncer | Datapath, memory and control blocks |
| uvm-vip | planned | Reusable APB, UART, SPI and I2C agents with active and passive modes |

The full set before the split is at the commit tagged `pre-split`.

## License

MIT for the testbench code and the RTL written for these repositories, see [LICENSE](LICENSE). The third-party DUTs keep their own licenses, see [LICENSE-NOTES.md](LICENSE-NOTES.md) and the same file in each repository.
