# UVM-IP-Verification

Author: Nguyen Dinh Nhat Nguyen

UVM testbenches for 30 small IP blocks and a reusable VIP (APB, UART, SPI and I2C agents), with scoreboards, reference models, SVA, functional coverage and bug-injection runs that prove each testbench can fail. Simulated with Questa 10.2c (UVM 1.1d).

The IPs now live in separate repositories, grouped by topic. This repository keeps the index and the history up to the split.

<!-- dashboard:start -->
![IPs and agents](https://img.shields.io/badge/IPs%20and%20agents-36-blue)
![normal runs](https://img.shields.io/badge/normal%20runs-68%20of%2068%20pass-brightgreen)
![bug runs](https://img.shields.io/badge/bug%20runs-66%20of%2066%20caught-brightgreen)

| Repository | IPs | Normal runs passed | Bug runs caught | Focus |
|---|---|---|---|---|
| [uvm-apb-peripherals](https://github.com/NguyenDinhNhatNguyen/uvm-apb-peripherals) | apb_gpio, apb_timer, watchdog, apb_intc, apb_pwm, apb_uart | 7 of 7 | 12 of 12 | APB peripherals with configuration registers and interrupts |
| [uvm-bus-bridges](https://github.com/NguyenDinhNhatNguyen/uvm-bus-bridges) | axil_regfile, apb2wb, ahb2apb | 3 of 3 | 6 of 6 | Bus protocols: AHB-Lite, APB, Wishbone, AXI4-Lite |
| [uvm-serial-comm](https://github.com/NguyenDinhNhatNguyen/uvm-serial-comm) | uart_rx, spi_master, uart_tx, i2c_master, spi_slave, uart_fifo | 8 of 8 | 10 of 10 | Serial peripherals: UART, SPI, I2C |
| [uvm-cdc-async](https://github.com/NguyenDinhNhatNguyen/uvm-cdc-async) | async_fifo, cdc_handshake | 2 of 2 | 4 of 4 | Clock domain crossing |
| [uvm-fundamentals](https://github.com/NguyenDinhNhatNguyen/uvm-fundamentals) | sync_fifo, mux, arbiter, alu, sync_ram, crc8, barrel_shifter, lfsr, divider, multiplier, debouncer, clk_div, ecc_secded | 18 of 18 | 27 of 27 | Datapath, memory and control blocks |
| [uvm-vip](https://github.com/NguyenDinhNhatNguyen/uvm-vip) | apb agent, uart agent, apb reg adapter, apb_slave agent, spi agent, i2c agent | 30 of 30 | 7 of 7 | Reusable APB (master, slave, uvm_reg adapter), UART, SPI and I2C agents, active and passive |
<!-- dashboard:end -->

The table and the [dashboard page](https://nguyendinhnhatnguyen.github.io/UVM-IP-Verification/) are written by `scripts/make_dashboard.py` from the saved regression tables in `results/`:

```
python scripts/make_dashboard.py results/*.txt
```

The full set before the split is at the commit tagged `pre-split`.

## License

MIT for the testbench code and the RTL written for these repositories, see [LICENSE](LICENSE). The third-party DUTs keep their own licenses, see [LICENSE-NOTES.md](LICENSE-NOTES.md) and the same file in each repository.
