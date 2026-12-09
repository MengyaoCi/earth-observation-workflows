library(readxl)
library(dplyr)
library(tidyr)
library(ggplot2)
library(patchwork)
library(cowplot)
library(ggnewscale)  # 新增：用于多个fill scale

# ---- 文件路径 ----
excel_path <- "data/LOCAL_PATH_01/"

# ---- 变量顺序 ----
vars <- c("VR","LST","UR","AP","LU","HER","GDP1","GDP2","GDP3","ISL1","ISL2","AREA","DCC")
index <- setNames(seq_along(vars), vars)

# ---- 读取并处理 sheet1/sheet2 （热力图用）----
read_and_canonicalize <- function(path, sheet) {
  raw <- read_excel(path, sheet = sheet)
  nm <- names(raw)
  pick <- function(pattern) nm[grep(pattern, nm, ignore.case = TRUE, perl = TRUE)][1]
  x1   <- pick("^x1[_ ]?variable$")
  x2   <- pick("^x2[_ ]?variable$")
  qv   <- pick("^q[_ ]?interaction$")
  typ  <- pick("^interaction[_ ]?type$")
  stopifnot(!is.na(x1), !is.na(x2), !is.na(qv), !is.na(typ))
  
  raw %>%
    transmute(
      X1 = as.character(.data[[x1]]),
      X2 = as.character(.data[[x2]]),
      Q_interaction = suppressWarnings(as.numeric(.data[[qv]])),
      Interaction_Type = as.character(.data[[typ]])
    ) %>%
    filter(X1 %in% vars, X2 %in% vars) %>%
    mutate(
      i1 = index[X1], i2 = index[X2],
      A  = ifelse(i1 <= i2, X1, X2),
      B  = ifelse(i1 <= i2, X2, X1)
    ) %>%
    group_by(A, B) %>%
    slice_max(order_by = Q_interaction, n = 1, with_ties = FALSE) %>%
    ungroup() %>%
    select(A, B, Q_interaction, Interaction_Type)
}

df1 <- read_and_canonicalize(excel_path, sheet = 1) # sheet1 = 2000–2009
df2 <- read_and_canonicalize(excel_path, sheet = 2) # sheet2 = 2010–2020

# ---- 构造 grid ----
grid <- expand_grid(Y = vars, X = vars) %>%
  mutate(
    iY = index[Y], iX = index[X],
    A  = ifelse(iY <= iX, Y, X),
    B  = ifelse(iY <= iX, X, Y)
  ) %>%
  left_join(df1 %>% rename(Q1 = Q_interaction, T1 = Interaction_Type), by = c("A","B")) %>%
  left_join(df2 %>% rename(Q2 = Q_interaction, T2 = Interaction_Type), by = c("A","B")) %>%
  mutate(
    Q_final    = case_when(iY < iX ~ Q2, iY > iX ~ Q1, TRUE ~ NA_real_),
    Type_final = case_when(iY < iX ~ T2, iY > iX ~ T1, TRUE ~ NA_character_),
    X = factor(X, levels = vars),
    Y = factor(Y, levels = rev(vars))
  )

# ---- 分离数据：Enhance, nonlinear 和其他类型 ----
grid_bivariate <- grid %>% filter(Type_final == "Enhance, nonlinear")
grid_other <- grid %>% filter(Type_final != "Enhance, nonlinear" | is.na(Type_final))

# ---- 调色方案（非bivariate类型）----
types_present <- unique(na.omit(grid_other$Type_final))
default_map <- c(
  "Independent (approx.)" = "#A6CEE3",
  "Enhance, bivariate" = "#1F78B4"
)
missing_types <- setdiff(types_present, names(default_map))
if (length(missing_types)) {
  extra_cols <- hcl.colors(length(missing_types), "Set3")
  names(extra_cols) <- missing_types
  fill_map <- c(default_map, extra_cols)
} else {
  fill_map <- default_map
}
fill_map <- fill_map[names(fill_map) %in% types_present]

# ---- 热力图（分层绘制）----
heatmap_plot <- ggplot() +
  # 第一层：其他类型（离散颜色）
  geom_tile(data = grid_other, aes(x = X, y = Y, fill = Type_final), 
            color = "grey85", linewidth = 0.3) +
  scale_fill_manual(
    name = "Interaction type",
    values = fill_map, na.value = "white", drop = FALSE
  ) +
  # 启用新的fill scale
  new_scale_fill() +
  # 第二层：Enhance, nonlinear（渐变色）
  geom_tile(data = grid_bivariate, aes(x = X, y = Y, fill = Q_final),
            color = "grey85", linewidth = 0.3) +
  scale_fill_gradient(
    name = bquote("Enhance, nonlinear" ~ "\n"(Q / 10^-3)),
    low = "#DBF1E8",
    high = "#33A02C",
    na.value = "white"
  )+
  # 添加数值标签
  geom_text(data = grid, aes(x = X, y = Y, 
                             label = ifelse(is.na(Q_final), "", sprintf("%.2f", Q_final))),
            family = "Arial", size = 3.5) +
  scale_x_discrete(position = "top") +
  coord_fixed() +
  labs(x = NULL, y = NULL) +
  theme_minimal(base_family = "Arial", base_size = 13) +
  theme(
    panel.grid = element_blank(),
    axis.text.x.top = element_text(
      angle = 45, hjust = 0, vjust = 0,
      color = "black", size = 13, family = "Arial"
    ),
    axis.text.y = element_text(
      color = "black", size = 13, family = "Arial"
    ),
    legend.position = "right",
    legend.spacing.y = unit(12, "pt"),
    legend.text = element_text(size = 11, family = "Arial"),
    legend.title = element_text(size = 12, family = "Arial"),
    plot.margin = margin(t = 20, r = 10, b = 5, l = 5, unit = "pt")
  )

# ---- 显示 & 保存 ----
print(heatmap_plot)

ggsave("interaction_heatmap.png", heatmap_plot,
       width = 11, height = 8, dpi = 300, bg = "white")
