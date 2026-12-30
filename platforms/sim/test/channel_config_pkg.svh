`ifndef CHANNEL_CONFIG_PKG_SVH
`define CHANNEL_CONFIG_PKG_SVH

package channel_config_pkg;
    localparam int unsigned CHANNEL_COUNT = 3;
    localparam int unsigned CHANNEL_DATA_WIDTH[CHANNEL_COUNT] = '{32, 128, 64};
    localparam int unsigned CYCLES_PER_WORD[CHANNEL_COUNT] = '{2, 3, 2};
endpackage

`endif  // CHANNEL_CONFIG_PKG_SVH
